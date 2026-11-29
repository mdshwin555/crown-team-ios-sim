import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../../core/theme/app_colors.dart';

/// The page handle on the right edge: shows the page being read, and dragging
/// it races through the lecture. While dragged, a bubble beside it says
/// "page / pages" so the student knows where they will land.
///
/// Lives in pdfrx's viewer overlay; [viewSize] is the viewer's size and the
/// insets keep the handle clear of the top bar and the tools bar.
class PageScrollThumb extends StatefulWidget {
  const PageScrollThumb({
    super.key,
    required this.controller,
    required this.viewSize,
    required this.topInset,
    required this.bottomInset,
    this.onHeld,
  });

  final PdfViewerController controller;
  final Size viewSize;
  final double topInset;
  final double bottomInset;

  /// True from the moment a finger lands on the handle until it lifts, so the
  /// screen can tell this drag from a page scroll (and keep its bars still).
  final ValueChanged<bool>? onHeld;

  @override
  State<PageScrollThumb> createState() => _PageScrollThumbState();
}

class _PageScrollThumbState extends State<PageScrollThumb> {
  static const _width = 34.0;
  static const _height = 44.0;

  bool _dragging = false;
  double _startFraction = 0;
  double _startY = 0;
  int? _lastPage;

  PdfViewerController get _controller => widget.controller;

  double get _track => widget.viewSize.height - widget.topInset - widget.bottomInset - _height;

  /// How far the document can scroll, and where scrolling starts, in
  /// document units (the same ones the viewer's matrix uses).
  ({double range, double min})? _scroll() {
    if (!_controller.isReady) return null;

    final view = _controller.visibleRect;
    final margin = _controller.params.boundaryMargin;
    final unbounded = margin == null || margin.vertical.isInfinite;
    final docHeight = _controller.documentSize.height + (unbounded ? 0 : margin.vertical);
    final range = docHeight - view.height;
    if (range <= 0) return null;

    return (range: range, min: unbounded ? 0.0 : -margin.top);
  }

  double _fraction(({double range, double min}) scroll) =>
      ((-_controller.value.y - scroll.min) / scroll.range).clamp(0.0, 1.0);

  void _onStart(DragStartDetails details) {
    final scroll = _scroll();
    if (scroll == null) return;
    setState(() => _dragging = true);
    _startFraction = _fraction(scroll);
    _startY = details.globalPosition.dy;
    _lastPage = _controller.pageNumber;
  }

  void _onUpdate(DragUpdateDetails details) {
    final scroll = _scroll();
    if (scroll == null || _track <= 0) return;

    final fraction = (_startFraction + (details.globalPosition.dy - _startY) / _track).clamp(0.0, 1.0);
    final matrix = _controller.value.clone()..y = -(fraction * scroll.range + scroll.min);
    _controller.value = matrix;

    // A light tick per page passed, like flicking through paper.
    final page = _controller.pageNumber;
    if (page != _lastPage) {
      _lastPage = page;
      HapticFeedback.selectionClick();
    }
  }

  void _onEnd() {
    if (_dragging) setState(() => _dragging = false);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Matrix4>(
      valueListenable: _controller,
      builder: (context, _, _) {
        final scroll = _scroll();
        if (scroll == null || _track <= 0) return const SizedBox.shrink();

        final top = widget.topInset + _fraction(scroll) * _track;
        final page = _controller.pageNumber ?? 1;

        return Stack(
          children: [
            // The bubble while dragging: big and plain, out of the finger's way.
            if (_dragging)
              Positioned(
                right: _width + 14,
                top: top + (_height - 40) / 2,
                height: 40,
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 14.w),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 10, offset: Offset(0, 3))],
                  ),
                  child: Text(
                    '$page / ${_controller.pageCount}',
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            Positioned(
              right: 0,
              top: top,
              width: _width,
              height: _height,
              // Raw pointer events arrive before any gesture is decided, and
              // reach this handle before the screen's own listener.
              child: Listener(
                onPointerDown: (_) => widget.onHeld?.call(true),
                onPointerUp: (_) => widget.onHeld?.call(false),
                onPointerCancel: (_) => widget.onHeld?.call(false),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  // A tap on the handle is its own: it must not toggle the bars.
                  onTap: () {},
                  onVerticalDragStart: _onStart,
                  onVerticalDragUpdate: _onUpdate,
                  onVerticalDragEnd: (_) => _onEnd(),
                  onVerticalDragCancel: _onEnd,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _dragging ? AppColors.primary : Colors.white,
                      // Flat against the edge, round towards the page.
                      borderRadius: const BorderRadius.horizontal(left: Radius.circular(12)),
                      border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
                      boxShadow: const [BoxShadow(color: Color(0x26000000), blurRadius: 8, offset: Offset(-1, 2))],
                    ),
                    child: Text(
                      '$page',
                      style: TextStyle(
                        color: _dragging ? Colors.white : AppColors.primary,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
