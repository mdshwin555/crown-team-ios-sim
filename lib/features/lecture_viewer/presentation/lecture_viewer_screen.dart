import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../core/di/injection.dart';
import '../../../core/session/session_cubit.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/state_views.dart';
import '../../archive/presentation/widgets/add_note_sheet.dart';
import '../../archive/presentation/widgets/lecture_notes_sheet.dart';
import '../../reviews/presentation/review_form_sheet.dart';
import '../../subjects/data/models/lecture.dart';
import 'cubit/lecture_viewer_cubit.dart';
import 'lecture_loading.dart';
import 'widgets/ink_layer.dart';
import 'widgets/ink_toolbar.dart';
import 'widgets/page_scroll_thumb.dart';

/// Room the floating tools bar takes at the bottom while editing.
const _toolbarReserve = 92.0;

class LectureViewerArgs {
  const LectureViewerArgs({required this.lecture, required this.subjectTitle});

  final Lecture lecture;
  final String subjectTitle;
}

/// Read-only lecture reader. Archive copies add the volunteer's
/// "إضافة ملاحظة" and "ملاحظاتي"; regular lectures offer a review sheet.
/// Like Drive, tapping the page hides/shows the top bar and the FAB.
///
/// "تعديل" in the top bar swaps the FAB for a tools bar (pen, highlighter,
/// eraser, undo, redo, and an eye that pauses drawing to scroll).
class LectureViewerScreen extends StatefulWidget {
  const LectureViewerScreen({super.key, required this.args});

  final LectureViewerArgs args;

  @override
  State<LectureViewerScreen> createState() => _LectureViewerScreenState();
}

class _LectureViewerScreenState extends State<LectureViewerScreen> {
  static const _duration = Duration(milliseconds: 220);

  /// Finger travel (logical px) in one direction before the bars react.
  static const _dragThreshold = 24.0;

  bool _chromeVisible = true;
  double _drag = 0;
  final Set<int> _pointers = {};

  /// A finger is on the page handle: that drag scrolls the lecture itself and
  /// must not also hide the bars (the re-layout swallowed the first drag).
  bool _thumbHeld = false;

  void _toggleChrome() => _setChrome(!_chromeVisible);

  void _setChrome(bool visible) {
    if (visible == _chromeVisible) return;
    setState(() => _chromeVisible = visible);
    _applySystemUi(visible);
  }

  // The PDF viewer exposes no scroll callback, so read the drag from raw
  // pointers: finger up = reading down (hide), finger down = back up (show).
  // Two-finger pinches are zooms, not scrolls, and are ignored.
  void _onPointerMove(PointerMoveEvent e) {
    if (_pointers.length != 1 || _thumbHeld) return;
    final dy = e.delta.dy;
    if (dy == 0) return;
    if (_drag.sign != dy.sign) _drag = 0;
    _drag += dy;
    if (_drag <= -_dragThreshold) _setChrome(false);
    if (_drag >= _dragThreshold) _setChrome(true);
  }

  static void _applySystemUi(bool visible) => visible
      ? SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: SystemUiOverlay.values)
      : SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  @override
  void dispose() {
    if (!_chromeVisible) _applySystemUi(true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lecture = widget.args.lecture;
    final userId = sl<SessionCubit>().state.user?.id ?? 0;

    return BlocProvider(
      create: (_) => LectureViewerCubit(repository: sl(), ink: sl(), userId: userId, lecture: lecture),
      child: BlocBuilder<LectureViewerCubit, LectureViewerState>(
        // Page numbers change constantly while scrolling, and rebuilding the
        // PDF widget on every one of them is what made the scroll stutter. The
        // screen is rebuilt only when the document or the mode changes; the
        // FAB reads the current page when it is tapped instead.
        buildWhen: (previous, current) => !previous.sameShellAs(current),
        builder: (context, state) {
          final cubit = context.read<LectureViewerCubit>();
          final editing = state.editing;

          return PopScope(
            // Back leaves edit mode first, then the lecture.
            canPop: !editing,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop && editing) cubit.toggleEditing();
            },
            child: Scaffold(
              backgroundColor: Colors.white,
              // The bar floats over the page so hiding it doesn't re-layout the PDF.
              extendBodyBehindAppBar: true,
              appBar: PreferredSize(
                preferredSize: const Size.fromHeight(kToolbarHeight),
                child: IgnorePointer(
                  ignoring: !_chromeVisible,
                  child: AnimatedSlide(
                    duration: _duration,
                    curve: Curves.easeOut,
                    offset: _chromeVisible ? Offset.zero : const Offset(0, -1),
                    child: AppBar(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      centerTitle: false,
                      // The lecture name only, in full: up to two smaller lines instead of an ellipsis.
                      title: Text(
                        lecture.title,
                        maxLines: 2,
                        style: TextStyle(fontSize: 15.sp, height: 1.3, fontWeight: FontWeight.w800, color: Colors.white),
                      ),
                      actions: [
                        if (lecture.isArchive && !editing)
                          IconButton(
                            tooltip: 'ملاحظاتي على هذه المحاضرة',
                            icon: const Icon(Iconsax.note_2),
                            onPressed: () =>
                                showLectureNotesSheet(context, lectureId: lecture.id, onGoToPage: cubit.goToPage),
                          ),
                        if (state.file != null)
                          editing
                              ? Padding(
                                  padding: EdgeInsetsDirectional.only(end: 8.w),
                                  child: TextButton(
                                    onPressed: cubit.toggleEditing,
                                    style: TextButton.styleFrom(
                                      foregroundColor: AppColors.primary,
                                      backgroundColor: Colors.white,
                                      padding: EdgeInsets.symmetric(horizontal: 16.w),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    ),
                                    child: Text('تم', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w800)),
                                  ),
                                )
                              : IconButton(
                                  tooltip: 'تعديل',
                                  icon: const Icon(Iconsax.edit_2),
                                  onPressed: cubit.toggleEditing,
                                ),
                      ],
                    ),
                  ),
                ),
              ),
              // While editing, the tools bar takes the FAB's place.
              floatingActionButton: state.file == null || editing
                  ? null
                  : IgnorePointer(
                      ignoring: !_chromeVisible,
                      child: AnimatedSlide(
                        duration: _duration,
                        curve: Curves.easeOut,
                        offset: _chromeVisible ? Offset.zero : const Offset(0, 2),
                        child: FloatingActionButton(
                          heroTag: 'lecture-add',
                          tooltip: lecture.isArchive ? 'إضافة ملاحظة' : 'إضافة ورقة مراجعة',
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          onPressed: () => lecture.isArchive
                              ? showAddNoteSheet(
                                  context,
                                  lectureId: lecture.id,
                                  // Read at tap time: the screen does not rebuild per page.
                                  currentPage: cubit.state.page,
                                  pageCount: cubit.state.pageCount,
                                )
                              : showReviewFormSheet(context, lectureId: lecture.id, lectureTitle: lecture.title),
                          child: const Icon(Icons.add_rounded, size: 30),
                        ),
                      ),
                    ),
              body: Stack(
                children: [
                  Positioned.fill(
                    child: Listener(
                      onPointerDown: (e) => _pointers.add(e.pointer),
                      onPointerUp: (e) => _pointers.remove(e.pointer),
                      onPointerCancel: (e) => _pointers.remove(e.pointer),
                      // The bars stay put while editing: the tools must not run away.
                      onPointerMove: state.file == null || editing ? null : _onPointerMove,
                      child: _Body(
                        state: state,
                        onRetry: cubit.load,
                        onTap: _toggleChrome,
                        onThumbHeld: (held) {
                          _thumbHeld = held;
                          _drag = 0;
                        },
                      ),
                    ),
                  ),
                  if (state.file != null)
                    PositionedDirectional(
                      start: 12.w,
                      end: 12.w,
                      bottom: MediaQuery.paddingOf(context).bottom + 12.h,
                      child: IgnorePointer(
                        ignoring: !editing,
                        child: AnimatedSlide(
                          duration: _duration,
                          curve: Curves.easeOutCubic,
                          offset: editing ? Offset.zero : const Offset(0, 1.6),
                          child: AnimatedOpacity(
                            duration: _duration,
                            opacity: editing ? 1 : 0,
                            child: const InkToolbar(),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.state, required this.onRetry, required this.onTap, required this.onThumbHeld});

  final LectureViewerState state;
  final VoidCallback onRetry;
  final VoidCallback onTap;
  final ValueChanged<bool> onThumbHeld;

  @override
  Widget build(BuildContext context) {
    if (state.error != null) {
      return MessageView(
        icon: Iconsax.cloud_cross,
        title: state.error!,
        actionLabel: 'إعادة المحاولة',
        onAction: onRetry,
        iconColor: AppColors.primary,
      );
    }

    final file = state.file;
    if (file == null) return LectureLoading(progress: state.progress);

    final cubit = context.read<LectureViewerCubit>();
    final drawing = state.drawing;
    final padding = MediaQuery.paddingOf(context);

    // PDFium renders the pages on the platform side. The cache extent keeps
    // the pages around the viewport already rendered, which is what removes
    // the per-page spinner the previous viewer showed while scrolling.
    final params = PdfViewerParams(
      margin: 4,
      backgroundColor: Colors.white,
      // Two and a half screens of pages kept ready above and below.
      verticalCacheExtent: 2.5,
      maxImageBytesCachedOnMemory: 192 * 1024 * 1024,
      // Read-only: nothing to select, nothing to copy.
      textSelectionParams: const PdfTextSelectionParams(enabled: false),
      // While a tool is in hand the finger draws, so the page must hold still.
      panEnabled: !drawing,
      scaleEnabled: !drawing,
      onViewerReady: (document, _) => cubit.onDocumentLoaded(document.pages.length),
      onPageChanged: (page) => cubit.onPageChanged(page ?? 1),
      // Reads the live state at paint time; the cubit calls invalidate() so a
      // new stroke repaints without rebuilding the viewer.
      pagePaintCallbacks: [
        (canvas, pageRect, page) => paintInk(
              canvas,
              pageRect,
              page,
              strokes: cubit.state.strokes,
              pending: cubit.state.pending,
              eraser: cubit.state.eraser,
            ),
      ],
      // The page handle on the right edge, clear of the top bar and the tools.
      viewerOverlayBuilder: (context, size, _) => [
        Positioned.fill(
          child: PageScrollThumb(
            controller: cubit.pdfController,
            viewSize: size,
            topInset: padding.top + kToolbarHeight + 8,
            bottomInset: padding.bottom + (state.editing ? _toolbarReserve : 16),
            onHeld: onThumbHeld,
          ),
        ),
      ],
      pageOverlaysBuilder: !drawing
          ? null
          : (context, pageRect, page) {
              // Height over width: the eraser measures distance in one unit.
              final aspect = pageRect.width == 0 ? 1.0 : pageRect.height / pageRect.width;
              return [
                Positioned.fill(
                  child: InkCaptureArea(
                    onStart: (point) => cubit.state.tool == InkTool.eraser
                        ? cubit.startErase(page.pageNumber, point, aspect)
                        : cubit.startStroke(page.pageNumber, point),
                    onMove: (point) => cubit.state.tool == InkTool.eraser
                        ? cubit.eraseAt(page.pageNumber, point, aspect)
                        : cubit.extendStroke(point),
                    onEnd: () => cubit.state.tool == InkTool.eraser ? cubit.endErase() : cubit.endStroke(),
                  ),
                ),
              ];
            },
      errorBannerBuilder: (context, error, stackTrace, documentRef) => MessageView(
        icon: Iconsax.cloud_cross,
        title: 'تعذّر فتح الملف',
        actionLabel: 'إعادة المحاولة',
        onAction: onRetry,
        iconColor: AppColors.primary,
      ),
    );

    // A local file lets PDFium page the document in from disk; only the web
    // build, which has no file system, hands over the bytes.
    final viewer = file.path != null
        ? PdfViewer.file(file.path!, controller: cubit.pdfController, params: params)
        : PdfViewer.data(file.bytes!, sourceName: 'lecture', controller: cubit.pdfController, params: params);

    // The viewer owns pan and zoom, so the tap that toggles the bars is a
    // plain recogniser layered behind it. While editing, a tap is ink (or
    // nothing), and the bars stay where they are.
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: state.editing ? null : onTap,
      child: viewer,
    );
  }
}
