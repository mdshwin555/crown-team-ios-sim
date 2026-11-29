import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../data/lecture_ink.dart';
import '../cubit/lecture_viewer_cubit.dart';

/// Paints the student's strokes straight onto the page canvas.
///
/// pdfrx hands us the page rectangle in canvas coordinates, so normalised
/// points scale with it: the ink zooms and reflows with the page for free,
/// and no extra widget layer sits between the finger and the viewer.
void paintInk(
  Canvas canvas,
  Rect pageRect,
  PdfPage page, {
  required List<InkStroke> strokes,
  required InkStroke? pending,
  ({int page, Offset point})? eraser,
}) {
  final onPage = [
    for (final stroke in [...strokes, ?pending])
      if (stroke.page == page.pageNumber && stroke.points.isNotEmpty) stroke,
  ];

  Offset at(Offset normalised) => Offset(
        pageRect.left + normalised.dx * pageRect.width,
        pageRect.top + normalised.dy * pageRect.height,
      );

  // Markers first, so pen ink written over a highlight stays crisp on top.
  for (final stroke in [
    ...onPage.where((s) => s.highlighter),
    ...onPage.where((s) => !s.highlighter),
  ]) {
    final paint = Paint()
      ..strokeWidth = stroke.width * pageRect.width
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke
      ..isAntiAlias = true;

    if (stroke.highlighter) {
      // Multiply tints the paper and leaves the printed text dark and readable,
      // like a real marker; the flat ends sit neatly along a line of text.
      paint
        ..color = Color(stroke.color).withValues(alpha: 0.55)
        ..strokeCap = StrokeCap.square
        ..blendMode = BlendMode.multiply;
    } else {
      paint
        ..color = Color(stroke.color)
        ..strokeCap = StrokeCap.round;
    }

    // A single tap is a dot, not a line.
    if (stroke.points.length == 1) {
      final centre = at(stroke.points.first);
      paint.style = PaintingStyle.fill;
      if (stroke.highlighter) {
        canvas.drawRect(Rect.fromCenter(center: centre, width: paint.strokeWidth, height: paint.strokeWidth), paint);
      } else {
        canvas.drawCircle(centre, paint.strokeWidth / 2, paint);
      }
      continue;
    }

    canvas.drawPath(_smooth([for (final p in stroke.points) at(p)]), paint);
  }

  if (eraser != null && eraser.page == page.pageNumber) {
    final centre = at(eraser.point);
    final radius = InkPalette.eraserRadius * pageRect.width;
    canvas
      ..drawCircle(centre, radius, Paint()..color = Colors.white.withValues(alpha: 0.6))
      ..drawCircle(
        centre,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = Colors.black45,
      );
  }
}

/// A curve through the midpoints of the finger's samples: the corners a
/// straight polyline shows between samples become round, as on paper.
Path _smooth(List<Offset> points) {
  final path = Path()..moveTo(points.first.dx, points.first.dy);
  if (points.length == 2) return path..lineTo(points.last.dx, points.last.dy);

  for (var i = 1; i < points.length - 1; i++) {
    final mid = Offset.lerp(points[i], points[i + 1], 0.5)!;
    path.quadraticBezierTo(points[i].dx, points[i].dy, mid.dx, mid.dy);
  }
  return path..lineTo(points.last.dx, points.last.dy);
}

/// Catches the finger over one page while a drawing tool is active.
///
/// Sized to the page by pdfrx's overlay builder, so a local position divided
/// by the size is exactly the fraction stored in [InkStroke].
class InkCaptureArea extends StatelessWidget {
  const InkCaptureArea({
    super.key,
    required this.onStart,
    required this.onMove,
    required this.onEnd,
  });

  final void Function(Offset normalised) onStart;
  final void Function(Offset normalised) onMove;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        Offset? normalise(Offset local) {
          final size = constraints.biggest;
          if (size.isEmpty) return null;
          return Offset(
            (local.dx / size.width).clamp(0.0, 1.0),
            (local.dy / size.height).clamp(0.0, 1.0),
          );
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: (d) {
            final point = normalise(d.localPosition);
            if (point != null) onStart(point);
          },
          onPanUpdate: (d) {
            final point = normalise(d.localPosition);
            if (point != null) onMove(point);
          },
          onPanEnd: (_) => onEnd(),
          onPanCancel: onEnd,
          // A tap leaves a dot (or erases under the finger).
          onTapDown: (d) {
            final point = normalise(d.localPosition);
            if (point != null) onStart(point);
          },
          onTapUp: (_) => onEnd(),
        );
      },
    );
  }
}
