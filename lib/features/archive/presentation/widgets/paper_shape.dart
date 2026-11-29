import 'package:material_ui/material_ui.dart';

/// Paper silhouette with the trailing top corner folded over, used by the
/// archive's lecture files and the volunteer's notes. Mirrors in RTL.
class DogEarBorder extends ShapeBorder {
  const DogEarBorder({required this.fold, required this.radius, required this.foldColor, required this.outline});

  final double fold;
  final double radius;
  final Color foldColor;
  final Color outline;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => getOuterPath(rect, textDirection: textDirection);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final rtl = textDirection == TextDirection.rtl;
    final w = rect.width;
    final h = rect.height;
    final r = radius;
    final corner = Radius.circular(r);
    final cw = !rtl;

    // Built in LTR coordinates (fold at top-right), x mirrored for RTL.
    Offset p(double x, double y) => Offset(rect.left + (rtl ? w - x : x), rect.top + y);

    return Path()
      ..moveTo(p(r, 0).dx, p(r, 0).dy)
      ..lineTo(p(w - fold, 0).dx, rect.top)
      ..lineTo(p(w, fold).dx, rect.top + fold)
      ..lineTo(p(w, h - r).dx, rect.top + h - r)
      ..arcToPoint(p(w - r, h), radius: corner, clockwise: cw)
      ..lineTo(p(r, h).dx, rect.top + h)
      ..arcToPoint(p(0, h - r), radius: corner, clockwise: cw)
      ..lineTo(p(0, r).dx, rect.top + r)
      ..arcToPoint(p(r, 0), radius: corner, clockwise: cw)
      ..close();
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final rtl = textDirection == TextDirection.rtl;
    final w = rect.width;
    final rr = fold * 0.25;
    Offset p(double x, double y) => Offset(rect.left + (rtl ? w - x : x), rect.top + y);

    canvas.drawPath(
      getOuterPath(rect, textDirection: textDirection),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = outline,
    );

    // The folded-over flap.
    final a = p(w - fold, 0);
    final b = p(w - fold, fold - rr);
    final c = p(w - fold, fold);
    final d = p(w - fold + rr, fold);
    final e = p(w, fold);
    canvas.drawPath(
      Path()
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy)
        ..quadraticBezierTo(c.dx, c.dy, d.dx, d.dy)
        ..lineTo(e.dx, e.dy)
        ..close(),
      Paint()..color = foldColor,
    );
  }

  @override
  ShapeBorder scale(double t) => DogEarBorder(fold: fold * t, radius: radius * t, foldColor: foldColor, outline: outline);
}
