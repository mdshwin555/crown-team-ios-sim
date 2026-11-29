import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../theme/app_colors.dart';

/// Teal header with a curved bottom edge, used by the main tabs.
class ArcHeader extends StatelessWidget {
  const ArcHeader({
    super.key,
    required this.title,
    this.leading,
    this.trailing,
    this.height,
    this.child,
  });

  final String title;
  final Widget? leading;
  final Widget? trailing;
  final double? height;

  /// Shown under the title, inside the arc (settings puts the profile here).
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height:
          height ??
          math.max(
            150.h,
            MediaQuery.paddingOf(context).top +
                44.h +
                kMinInteractiveDimension +
                1,
          ),
      child: ClipPath(
        clipper: const _BottomArcClipper(),
        child: ColoredBox(
          color: AppColors.primary,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(12.w, 8.h, 12.w, 36.h),
              child: Column(
                children: [
                  Row(
                    children: [
                      SizedBox(width: 44.w, child: leading),
                      Expanded(
                        child: Text(
                          title,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 19.sp,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      SizedBox(width: 44.w, child: trailing),
                    ],
                  ),
                  if (child != null) Expanded(child: child!),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomArcClipper extends CustomClipper<Path> {
  const _BottomArcClipper();

  @override
  Path getClip(Size size) {
    const dip = 34.0;
    return Path()
      ..lineTo(0, size.height - dip)
      ..quadraticBezierTo(
        size.width / 2,
        size.height + dip,
        size.width,
        size.height - dip,
      )
      ..lineTo(size.width, 0)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
