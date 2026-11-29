import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../archive/presentation/widgets/archive_folder.dart';

/// Shown while a lecture downloads: a cloud dropping into a folder above a
/// wide progress bar with the percentage in its middle. With no size from the
/// server ([progress] 0), the bar sweeps instead of sitting at 0%.
class LectureLoading extends StatefulWidget {
  const LectureLoading({super.key, required this.progress});

  /// 0..1
  final double progress;

  @override
  State<LectureLoading> createState() => _LectureLoadingState();
}

class _LectureLoadingState extends State<LectureLoading> with SingleTickerProviderStateMixin {
  static const _ink = Color(0xFF1E1E1E);

  late final _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat(reverse: true);

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 40.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // The cloud bobs gently, as if dropping the file into the folder.
            AnimatedBuilder(
              animation: _anim,
              builder: (context, child) => Transform.translate(
                offset: Offset(0, Curves.easeInOut.transform(_anim.value) * 8.h),
                child: child,
              ),
              child: Icon(Icons.cloud_download_outlined, size: 76.r, color: _ink),
            ),
            SizedBox(height: 6.h),
            SizedBox(
              width: 150.r,
              height: 112.r,
              child: const CustomPaint(painter: _FolderPainter()),
            ),
            SizedBox(height: 56.h),
            _ProgressPill(progress: widget.progress, sweep: _anim),
          ],
        ),
      ),
    );
  }
}

/// A flat green folder with a dark outline, a darker lip along the bottom
/// and a highlight in the corner, after the reference illustration.
class _FolderPainter extends CustomPainter {
  const _FolderPainter();

  static const _fill = Color(0xFF47C694);
  static const _shade = Color(0xFF34A853);
  static const _shine = Color(0xFF7FF3E6);
  static const _ink = Color(0xFF1E1E1E);

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 3.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    // Fixed LTR: an illustration, its tab stays on the left like the reference.
    final path = FolderBorder(tabHeight: size.height * 0.14, radius: size.width * 0.1).getOuterPath(rect, textDirection: TextDirection.ltr);

    canvas.drawPath(path, Paint()..color = _fill);

    // Darker lip along the bottom and the right edge, inside the outline.
    canvas
      ..save()
      ..clipPath(path)
      ..drawRect(Rect.fromLTRB(rect.left, rect.bottom - size.height * 0.07, rect.right, rect.bottom), Paint()..color = _shade)
      ..drawRect(Rect.fromLTRB(rect.right - size.width * 0.035, rect.top, rect.right, rect.bottom), Paint()..color = _shade)
      ..restore();

    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeJoin = StrokeJoin.round
        ..color = _ink,
    );

    // Highlight in the top-left corner.
    final x = rect.left + size.width * 0.09;
    final top = rect.top + size.height * 0.26;
    canvas.drawPath(
      Path()
        ..moveTo(x, rect.top + size.height * 0.52)
        ..lineTo(x, top + size.height * 0.06)
        ..quadraticBezierTo(x, top, x + size.width * 0.06, top)
        ..lineTo(x + size.width * 0.15, top),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..color = _shine,
    );
  }

  @override
  bool shouldRepaint(_FolderPainter oldDelegate) => false;
}

/// Wide rounded bar with the percentage centred. The text is drawn twice,
/// coloured over the empty track and white over the filled part, so it stays
/// readable wherever the fill has reached.
class _ProgressPill extends StatelessWidget {
  const _ProgressPill({required this.progress, required this.sweep});

  final double progress;
  final Animation<double> sweep;

  static const _fill = Color(0xFF6FA3B0);

  @override
  Widget build(BuildContext context) {
    final height = 36.h;
    final radius = BorderRadius.circular(height / 2);
    final known = progress > 0;
    final label = '${(progress * 100).clamp(0, 100).round()}%';
    final textStyle = TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w800);

    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(
          children: [
            Positioned.fill(child: ColoredBox(color: _fill.withValues(alpha: 0.25))),
            if (known) ...[
              Center(child: Text(label, style: textStyle.copyWith(color: _fill))),
              // The fill grows from the start edge (right in Arabic).
              TweenAnimationBuilder<double>(
                tween: Tween(end: progress.clamp(0, 1)),
                duration: const Duration(milliseconds: 250),
                builder: (context, value, _) => ClipRect(
                  clipper: _StartClipper(fraction: value, textDirection: Directionality.of(context)),
                  child: ColoredBox(
                    color: _fill,
                    child: Center(child: Text(label, style: textStyle.copyWith(color: Colors.white))),
                  ),
                ),
              ),
            ] else
              // Unknown size: a segment sweeping back and forth.
              AnimatedBuilder(
                animation: sweep,
                builder: (context, _) => Align(
                  alignment: Alignment(Curves.easeInOut.transform(sweep.value) * 2 - 1, 0),
                  child: FractionallySizedBox(
                    widthFactor: 0.35,
                    heightFactor: 1,
                    child: DecoratedBox(decoration: BoxDecoration(color: _fill, borderRadius: radius)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Keeps the first [fraction] of the width, measured from the start edge.
class _StartClipper extends CustomClipper<Rect> {
  const _StartClipper({required this.fraction, required this.textDirection});

  final double fraction;
  final TextDirection textDirection;

  @override
  Rect getClip(Size size) {
    final width = size.width * fraction;
    return textDirection == TextDirection.rtl
        ? Rect.fromLTWH(size.width - width, 0, width, size.height)
        : Rect.fromLTWH(0, 0, width, size.height);
  }

  @override
  bool shouldReclip(_StartClipper oldClipper) => oldClipper.fraction != fraction || oldClipper.textDirection != textDirection;
}
