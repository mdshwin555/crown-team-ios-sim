import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';

import '../../../subjects/data/subjects_repository.dart';

/// Pastel folder colours, cycled per subject.
abstract final class ArchiveFolderPalette {
  static const List<Color> colors = [
    Color(0xFFC6B6F7), // lavender
    Color(0xFF6FD3A2), // mint
    Color(0xFFFBE27C), // lemon
    Color(0xFFFFB98E), // peach
    Color(0xFF9CCBF7), // sky
    Color(0xFFF7A8C6), // rose
    Color(0xFF8ED8D3), // teal
  ];

  static Color of(int index) => colors[index % colors.length];
}

/// Navigation payload for the lectures of one archive subject.
class ArchiveFolderArgs {
  const ArchiveFolderArgs({required this.subject, required this.colorIndex});

  final ArchiveSubject subject;
  final int colorIndex;
}

/// A subject drawn as a coloured folder card. Shared by the archive list and
/// the subject page header (the two are linked by a [Hero]).
class ArchiveFolder extends StatelessWidget {
  const ArchiveFolder({super.key, required this.subject, required this.color, this.onTap});

  final ArchiveSubject subject;
  final Color color;
  final VoidCallback? onTap;

  static const _ink = Color(0xFF1E1E1E);

  @override
  Widget build(BuildContext context) {
    final tabHeight = 34.h;
    final shape = FolderBorder(tabHeight: tabHeight, radius: 20.r);
    final pages = subject.lectures.fold<int>(0, (sum, l) => sum + l.pageCount);

    return Hero(
      tag: 'archive-folder-${subject.id}',
      child: Material(
        color: color,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: SizedBox(
            height: 140.h,
            child: Stack(
              children: [
                // Big faded emblem peeking from the bottom corner.
                PositionedDirectional(
                  end: -18.w,
                  bottom: -22.h,
                  child: Transform.rotate(
                    angle: -0.25,
                    child: Icon(Iconsax.archive_book, size: 120.r, color: Colors.white.withValues(alpha: 0.35)),
                  ),
                ),
                // Tab label.
                PositionedDirectional(
                  start: 16.w,
                  top: 0,
                  height: tabHeight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 20.r,
                        height: 20.r,
                        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                        child: Icon(Iconsax.book_1, size: 12.r, color: _ink),
                      ),
                      SizedBox(width: 6.w),
                      Text(
                        _lectureCount(subject.lectures.length),
                        style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w700, color: _ink.withValues(alpha: 0.75)),
                      ),
                    ],
                  ),
                ),
                // Body.
                Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(18.w, tabHeight + 14.h, 18.w, 16.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // One line, never cut: long names shrink to fit instead.
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          subject.title,
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(fontSize: 22.sp, fontWeight: FontWeight.w800, color: _ink),
                        ),
                      ),
                      const Spacer(),
                      if (pages > 0)
                        Text(
                          '$pages صفحة',
                          style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w600, color: _ink.withValues(alpha: 0.6)),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _lectureCount(int n) => switch (n) {
        0 => 'لا محاضرات بعد',
        1 => 'محاضرة واحدة',
        2 => 'محاضرتان',
        <= 10 => '$n محاضرات',
        _ => '$n محاضرة',
      };
}

/// Folder silhouette: a rounded body with a tab on the leading edge that
/// curves smoothly down into the body. Mirrors itself in RTL.
class FolderBorder extends ShapeBorder {
  const FolderBorder({required this.tabHeight, required this.radius});

  final double tabHeight;
  final double radius;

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
    final t = tabHeight;
    final tabWidth = w * 0.42;
    final curve = t * 0.9;
    final corner = Radius.circular(r);

    // Build in LTR coordinates, then mirror x for RTL.
    Offset p(double x, double y) => Offset(rect.left + (rtl ? w - x : x), rect.top + y);
    final cw = !rtl;

    final path = Path()..moveTo(p(0, r).dx, p(0, r).dy);
    path
      ..arcToPoint(p(r, 0), radius: corner, clockwise: cw)
      ..lineTo(p(tabWidth - curve, 0).dx, rect.top)
      ..cubicTo(
        p(tabWidth, 0).dx, rect.top,
        p(tabWidth, t).dx, rect.top + t,
        p(tabWidth + curve, t).dx, rect.top + t,
      )
      ..lineTo(p(w - r, t).dx, rect.top + t)
      ..arcToPoint(p(w, t + r), radius: corner, clockwise: cw)
      ..lineTo(p(w, h - r).dx, rect.top + h - r)
      ..arcToPoint(p(w - r, h), radius: corner, clockwise: cw)
      ..lineTo(p(r, h).dx, rect.top + h)
      ..arcToPoint(p(0, h - r), radius: corner, clockwise: cw)
      ..close();
    return path;
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => FolderBorder(tabHeight: tabHeight * t, radius: radius * t);
}
