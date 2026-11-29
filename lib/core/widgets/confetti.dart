import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Coloured paper pieces falling once from the top, swaying and spinning.
/// Draws over its parent without taking touches, and is skipped when the
/// phone asks for reduced motion.
class ConfettiRain extends StatefulWidget {
  const ConfettiRain({super.key, required this.colors, this.count = 90, this.duration = const Duration(seconds: 3)});

  final List<Color> colors;
  final int count;
  final Duration duration;

  @override
  State<ConfettiRain> createState() => _ConfettiRainState();
}

class _ConfettiRainState extends State<ConfettiRain> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: widget.duration);
  late final List<_Piece> _pieces;

  @override
  void initState() {
    super.initState();
    final random = math.Random();
    _pieces = List.generate(widget.count, (_) => _Piece.random(random, widget.colors));
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) setState(() {});
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_controller.isAnimating && !_controller.isCompleted && !MediaQuery.disableAnimationsOf(context)) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Done (or never started): nothing left to draw.
    if (!_controller.isAnimating) return const SizedBox.shrink();
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(size: Size.infinite, painter: _ConfettiPainter(_pieces, _controller)),
      ),
    );
  }
}

class _Piece {
  _Piece.random(math.Random r, List<Color> colors)
      : x = r.nextDouble(),
        delay = r.nextDouble() * 0.3,
        fall = 0.75 + r.nextDouble() * 0.5,
        sway = 8 + r.nextDouble() * 18,
        swaySpeed = 1 + r.nextDouble() * 2,
        spin = (r.nextBool() ? 1 : -1) * (2 + r.nextDouble() * 5),
        width = 6 + r.nextDouble() * 5,
        height = 10 + r.nextDouble() * 8,
        color = colors[r.nextInt(colors.length)];

  /// Start across the width (0..1).
  final double x;

  /// Share of the run before it starts falling.
  final double delay;

  /// Speed factor: below 1 lingers, above 1 drops faster.
  final double fall;
  final double sway;
  final double swaySpeed;
  final double spin;
  final double width;
  final double height;
  final Color color;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.pieces, this.animation) : super(repaint: animation);

  final List<_Piece> pieces;
  final Animation<double> animation;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    final paint = Paint();
    for (final p in pieces) {
      final local = ((t - p.delay) / (1 - p.delay)).clamp(0.0, 1.0);
      if (local == 0) continue;
      final y = -p.height + local * p.fall * (size.height + 2 * p.height);
      if (y > size.height + p.height) continue;
      final x = p.x * size.width + math.sin(local * math.pi * 2 * p.swaySpeed) * p.sway;
      // Fades out over the last fifth of the run.
      final fade = local > 0.8 ? (1 - local) / 0.2 : 1.0;
      paint.color = p.color.withValues(alpha: fade);
      canvas
        ..save()
        ..translate(x, y)
        ..rotate(local * p.spin)
        // Squashing the width with a cosine makes the paper look like it flips.
        ..scale(math.cos(local * math.pi * p.swaySpeed * 2).abs().clamp(0.25, 1.0), 1)
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: p.width, height: p.height),
            const Radius.circular(1.5),
          ),
          paint,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.pieces != pieces;
}
