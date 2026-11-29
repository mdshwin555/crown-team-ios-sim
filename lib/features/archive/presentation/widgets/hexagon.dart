import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// A pointy-top hexagon with rounded corners: a soft tint of [color] with a
/// [color] outline, and [child] centred inside. Height follows the width.
class HexagonTile extends StatelessWidget {
  const HexagonTile({super.key, required this.width, required this.color, required this.child, this.strokeWidth = 1.6});

  final double width;
  final Color color;
  final Widget child;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: width * 2 / math.sqrt(3),
      child: CustomPaint(
        painter: _HexagonPainter(color: color, strokeWidth: strokeWidth),
        child: Center(child: child),
      ),
    );
  }
}

class _HexagonPainter extends CustomPainter {
  const _HexagonPainter({required this.color, required this.strokeWidth});

  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final inset = strokeWidth / 2;
    final w = size.width - strokeWidth;
    final h = size.height - strokeWidth;
    final vertices = [
      Offset(inset + w / 2, inset),
      Offset(inset + w, inset + h / 4),
      Offset(inset + w, inset + h * 3 / 4),
      Offset(inset + w / 2, inset + h),
      Offset(inset, inset + h * 3 / 4),
      Offset(inset, inset + h / 4),
    ];

    // Round each corner: stop short of the vertex and curve through it.
    final r = w * 0.14;
    final path = Path();
    for (var i = 0; i < vertices.length; i++) {
      final prev = vertices[(i + vertices.length - 1) % vertices.length];
      final curr = vertices[i];
      final next = vertices[(i + 1) % vertices.length];
      final a = curr + _towards(curr, prev, r);
      final b = curr + _towards(curr, next, r);
      i == 0 ? path.moveTo(a.dx, a.dy) : path.lineTo(a.dx, a.dy);
      path.quadraticBezierTo(curr.dx, curr.dy, b.dx, b.dy);
    }
    path.close();

    canvas
      ..drawPath(path, Paint()..color = color.withValues(alpha: 0.12))
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..color = color.withValues(alpha: 0.85),
      );
  }

  static Offset _towards(Offset from, Offset to, double distance) {
    final d = to - from;
    return d / d.distance * distance;
  }

  @override
  bool shouldRepaint(_HexagonPainter oldDelegate) => oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}
