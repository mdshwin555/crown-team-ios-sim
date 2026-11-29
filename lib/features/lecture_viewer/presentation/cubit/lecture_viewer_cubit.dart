import 'dart:async';
import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../../core/device/screen_orientation.dart';
import '../../../../core/network/api_exception.dart';
import '../../../subjects/data/models/lecture.dart';
import '../../data/lecture_file_repository.dart';
import '../../data/lecture_ink.dart';

/// What the finger does in edit mode. [view] is the eye: the page scrolls
/// and zooms as usual and nothing is drawn.
enum InkTool { view, pen, highlighter, eraser }

class LectureViewerState extends Equatable {
  const LectureViewerState({
    this.progress = 0,
    this.file,
    this.error,
    this.page = 1,
    this.pageCount = 0,
    this.editing = false,
    this.tool = InkTool.pen,
    this.penColor = InkPalette.penDefault,
    this.penWidth = InkPalette.penMedium,
    this.markerColor = InkPalette.markerDefault,
    this.markerWidth = InkPalette.markerMedium,
    this.canUndo = false,
    this.canRedo = false,
    this.strokes = const [],
    this.pending,
    this.eraser,
  });

  final double progress;
  final LectureFile? file;
  final String? error;
  final int page;
  final int pageCount;

  /// Edit mode: the tools bar replaces the "+" button.
  final bool editing;
  final InkTool tool;
  final int penColor;
  final double penWidth;
  final int markerColor;
  final double markerWidth;
  final bool canUndo;
  final bool canRedo;

  /// Everything the student has drawn on this lecture, all pages.
  final List<InkStroke> strokes;

  /// The stroke being drawn right now, not yet committed.
  final InkStroke? pending;

  /// Where the eraser is touching, to paint its ring under the finger.
  final ({int page, Offset point})? eraser;

  bool get isLoading => file == null && error == null;

  /// The finger draws (or erases) instead of scrolling.
  bool get drawing => editing && tool != InkTool.view;

  bool get hasInkOnPage => strokes.any((s) => s.page == page);

  LectureViewerState copyWith({
    double? progress,
    LectureFile? file,
    String? error,
    int? page,
    int? pageCount,
    bool? editing,
    InkTool? tool,
    int? penColor,
    double? penWidth,
    int? markerColor,
    double? markerWidth,
    bool? canUndo,
    bool? canRedo,
    List<InkStroke>? strokes,
    InkStroke? pending,
    bool clearPending = false,
    ({int page, Offset point})? eraser,
    bool clearEraser = false,
  }) =>
      LectureViewerState(
        progress: progress ?? this.progress,
        file: file ?? this.file,
        error: error,
        page: page ?? this.page,
        pageCount: pageCount ?? this.pageCount,
        editing: editing ?? this.editing,
        tool: tool ?? this.tool,
        penColor: penColor ?? this.penColor,
        penWidth: penWidth ?? this.penWidth,
        markerColor: markerColor ?? this.markerColor,
        markerWidth: markerWidth ?? this.markerWidth,
        canUndo: canUndo ?? this.canUndo,
        canRedo: canRedo ?? this.canRedo,
        strokes: strokes ?? this.strokes,
        pending: clearPending ? null : (pending ?? this.pending),
        eraser: clearEraser ? null : (eraser ?? this.eraser),
      );

  /// What the screen is rebuilt from. Page numbers are deliberately excluded:
  /// they change on every scroll, and rebuilding the PDF widget that often is
  /// what made scrolling stutter. Ink is painted by a canvas callback that
  /// reads the live state, so it is not part of this either.
  bool sameShellAs(LectureViewerState other) =>
      file == other.file &&
      error == other.error &&
      progress == other.progress &&
      editing == other.editing &&
      drawing == other.drawing;

  /// What the tools bar shows.
  bool sameToolbarAs(LectureViewerState other) =>
      editing == other.editing &&
      tool == other.tool &&
      penColor == other.penColor &&
      penWidth == other.penWidth &&
      markerColor == other.markerColor &&
      markerWidth == other.markerWidth &&
      canUndo == other.canUndo &&
      canRedo == other.canRedo;

  @override
  List<Object?> get props => [
        progress,
        file,
        error,
        page,
        pageCount,
        editing,
        tool,
        penColor,
        penWidth,
        markerColor,
        markerWidth,
        canUndo,
        canRedo,
        strokes,
        pending?.points.length,
        eraser,
      ];
}

/// Colours and widths offered in the tools bar. Widths are fractions of the
/// page width, so ink looks the same on every screen and at every zoom.
abstract final class InkPalette {
  static const penDefault = 0xFFE53935;
  static const pens = [0xFFE53935, 0xFF212121, 0xFF1E63D6, 0xFF10545B, 0xFF2E9E5B];

  static const markerDefault = 0xFFFFE94D;
  static const markers = [0xFFFFE94D, 0xFF8BE28B, 0xFFFF9ACB, 0xFF7FD8F0];

  static const penMedium = 0.0045;
  static const penWidths = [0.0025, penMedium, 0.008];

  static const markerMedium = 0.025;
  static const markerWidths = [0.015, markerMedium, 0.038];

  /// The eraser's reach around the finger, as a fraction of the page width.
  static const eraserRadius = 0.025;
}

/// Read-only lecture viewer: no download, share, print or text selection;
/// screenshots are blocked app-wide. The student may draw on the pages, and
/// those drawings stay on this device.
class LectureViewerCubit extends Cubit<LectureViewerState> {
  LectureViewerCubit({
    required this._repository,
    required this._ink,
    required this.userId,
    required this.lecture,
  })  : super(const LectureViewerState()) {
    // The only screen allowed sideways; portrait comes back in close().
    unawaited(ScreenOrientation.allowLandscape());
    load();
  }

  final LectureFileRepository _repository;
  final LectureInkStore _ink;
  final int userId;
  final Lecture lecture;
  final PdfViewerController pdfController = PdfViewerController();
  final CancelToken _cancel = CancelToken();

  /// Ink is saved after a short pause instead of on every finger lift.
  Timer? _saveDebounce;

  Future<void> load() async {
    emit(const LectureViewerState());
    try {
      final file = await _repository.open(
        userId: userId,
        lecture: lecture,
        cancelToken: _cancel,
        onProgress: (p) {
          if (!isClosed) emit(state.copyWith(progress: p));
        },
      );
      final strokes = await _ink.load(userId, lecture.id);
      if (!isClosed) emit(state.copyWith(file: file, progress: 1, strokes: strokes));
    } on ApiException catch (e) {
      if (!isClosed) emit(state.copyWith(error: e.message));
    }
  }

  void onDocumentLoaded(int pageCount) {
    if (!isClosed) emit(state.copyWith(pageCount: pageCount));
  }

  void onLoadFailed(String reason) {
    if (!isClosed) emit(state.copyWith(error: 'تعذّر فتح الملف: $reason'));
  }

  void onPageChanged(int page) {
    if (!isClosed) emit(state.copyWith(page: page));
  }

  void goToPage(int page) {
    if (pdfController.isReady) unawaited(pdfController.goToPage(pageNumber: page));
  }

  // ── Edit mode ─────────────────────────────────────────────────────────

  /// Strokes as they were before each change, for undo; and the undone ones.
  final List<List<InkStroke>> _undo = [];
  final List<List<InkStroke>> _redo = [];
  static const _historyLimit = 100;

  /// Strokes when the current eraser gesture began: the whole wipe is one undo.
  List<InkStroke>? _beforeErase;

  void toggleEditing() {
    emit(state.copyWith(editing: !state.editing, clearPending: true, clearEraser: true));
    _repaint();
  }

  void selectTool(InkTool tool) => emit(state.copyWith(tool: tool, clearPending: true, clearEraser: true));

  /// The tool the eye hands back when scrolling is switched off again.
  InkTool _lastDrawingTool = InkTool.pen;

  /// The eye: pause drawing to scroll and zoom freely, then resume the same tool.
  void toggleView() {
    if (state.tool == InkTool.view) {
      selectTool(_lastDrawingTool);
    } else {
      _lastDrawingTool = state.tool;
      selectTool(InkTool.view);
    }
  }

  void setPenColor(int color) => emit(state.copyWith(penColor: color, tool: InkTool.pen));

  void setPenWidth(double width) => emit(state.copyWith(penWidth: width, tool: InkTool.pen));

  void setMarkerColor(int color) => emit(state.copyWith(markerColor: color, tool: InkTool.highlighter));

  void setMarkerWidth(double width) => emit(state.copyWith(markerWidth: width, tool: InkTool.highlighter));

  void startStroke(int page, Offset point) {
    final marker = state.tool == InkTool.highlighter;
    emit(state.copyWith(
      pending: InkStroke(
        page: page,
        points: [point],
        color: marker ? state.markerColor : state.penColor,
        width: marker ? state.markerWidth : state.penWidth,
        highlighter: marker,
      ),
    ));
    _repaint();
  }

  void extendStroke(Offset point) {
    final pending = state.pending;
    if (pending == null) return;

    // Skip points the finger barely moved: fewer points, smoother curve.
    final last = pending.points.last;
    if ((point - last).distanceSquared < 0.00002) return;

    emit(state.copyWith(pending: pending.copyWithPoint(point)));
    _repaint();
  }

  void endStroke() {
    final pending = state.pending;
    if (pending == null) return;

    _commit([...state.strokes, pending], clearPending: true);
  }

  /// [aspect] is the page's height over its width: points are fractions of
  /// each side, and distances must be measured in one unit.
  void startErase(int page, Offset point, double aspect) {
    // A press that turns into a drag starts twice; the wipe began at the first.
    _beforeErase ??= state.strokes;
    eraseAt(page, point, aspect);
  }

  void eraseAt(int page, Offset point, double aspect) {
    final kept = [
      for (final stroke in state.strokes)
        if (!_touches(stroke, page, point, aspect)) stroke,
    ];
    emit(state.copyWith(
      strokes: kept.length == state.strokes.length ? null : kept,
      eraser: (page: page, point: point),
    ));
    _repaint();
  }

  void endErase() {
    final before = _beforeErase;
    _beforeErase = null;
    emit(state.copyWith(clearEraser: true));
    _repaint();
    if (before == null || identical(before, state.strokes)) return;

    _pushHistory(before);
    emit(state.copyWith(canUndo: true, canRedo: false));
    _scheduleSave();
  }

  static bool _touches(InkStroke stroke, int page, Offset point, double aspect) {
    if (stroke.page != page) return false;

    Offset unit(Offset o) => Offset(o.dx, o.dy * aspect);
    final p = unit(point);
    final reach = InkPalette.eraserRadius + stroke.width / 2;
    final reach2 = reach * reach;

    final points = stroke.points;
    if (points.length == 1) return (unit(points.first) - p).distanceSquared <= reach2;

    for (var i = 1; i < points.length; i++) {
      if (_segmentDistance2(p, unit(points[i - 1]), unit(points[i])) <= reach2) return true;
    }
    return false;
  }

  /// Squared distance from [p] to the segment [a]-[b].
  static double _segmentDistance2(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final length2 = ab.distanceSquared;
    if (length2 == 0) return (p - a).distanceSquared;

    final t = (((p.dx - a.dx) * ab.dx + (p.dy - a.dy) * ab.dy) / length2).clamp(0.0, 1.0);
    return (p - (a + ab * t)).distanceSquared;
  }

  void clearPage() {
    final kept = state.strokes.where((s) => s.page != state.page).toList();
    if (kept.length == state.strokes.length) return;

    _commit(kept);
  }

  void undo() {
    if (_undo.isEmpty) return;
    _redo.add(state.strokes);
    _restore(_undo.removeLast());
  }

  void redo() {
    if (_redo.isEmpty) return;
    _undo.add(state.strokes);
    _restore(_redo.removeLast());
  }

  void _restore(List<InkStroke> strokes) {
    emit(state.copyWith(
      strokes: strokes,
      canUndo: _undo.isNotEmpty,
      canRedo: _redo.isNotEmpty,
      clearPending: true,
    ));
    _repaint();
    _scheduleSave();
  }

  /// A new change: the old strokes become undoable and the redo trail ends.
  void _commit(List<InkStroke> next, {bool clearPending = false}) {
    _pushHistory(state.strokes);
    emit(state.copyWith(strokes: next, canUndo: true, canRedo: false, clearPending: clearPending));
    _repaint();
    _scheduleSave();
  }

  void _pushHistory(List<InkStroke> strokes) {
    _undo.add(strokes);
    if (_undo.length > _historyLimit) _undo.removeAt(0);
    _redo.clear();
  }

  /// Repaints the pages without rebuilding the viewer: the ink is drawn by a
  /// canvas callback that reads this state, so a repaint is all it needs.
  void _repaint() {
    if (pdfController.isReady) pdfController.invalidate();
  }

  void _scheduleSave() {
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 600), _saveNow);
  }

  Future<void> _saveNow() => _ink.save(userId, lecture.id, state.strokes);

  @override
  Future<void> close() {
    unawaited(ScreenOrientation.portraitOnly());
    _saveDebounce?.cancel();
    // Leaving the screen must not lose the last stroke.
    unawaited(_saveNow());
    _cancel.cancel();
    return super.close();
  }
}
