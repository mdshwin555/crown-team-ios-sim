import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../theme/app_colors.dart';

/// A rounded card with a pastel icon block, a title and a subtitle. Used by
/// the subject's lectures, exams and the review sheets.
class AccentTile extends StatelessWidget {
  const AccentTile({
    super.key,
    this.icon,
    this.color,
    this.leading,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.subtitleColor,
    this.enabled = true,
  }) : assert(leading != null || (icon != null && color != null), 'an icon block or a leading widget');

  final IconData? icon;

  /// The icon block's colour (a pastel from the folder palette).
  final Color? color;

  /// Replaces the icon block (the lecture's small paper).
  final Widget? leading;
  final String title;
  final String subtitle;
  final Color? subtitleColor;
  final VoidCallback onTap;

  /// Off for locked items: greyed out, still tappable (to explain why).
  final bool enabled;

  static const _ink = Color(0xFF1E1E1E);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final block = enabled ? (color ?? AppColors.muted) : AppColors.muted.withValues(alpha: 0.35);
    final radius = BorderRadius.circular(20.r);

    return Padding(
      padding: EdgeInsets.only(bottom: 12.h),
      child: Material(
        color: scheme.surface,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(12.r),
            child: Row(
              children: [
                leading ??
                    Container(
                      width: 52.r,
                      height: 52.r,
                      decoration: BoxDecoration(color: block, borderRadius: BorderRadius.circular(16.r)),
                      child: Icon(icon, size: 24.r, color: _ink.withValues(alpha: enabled ? 0.85 : 0.5)),
                    ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.sp,
                          height: 1.35,
                          fontWeight: FontWeight.w800,
                          color: enabled ? scheme.onSurface : scheme.onSurface.withValues(alpha: 0.5),
                        ),
                      ),
                      SizedBox(height: 3.h),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                          color: subtitleColor ?? AppColors.textSecondary,
                        ),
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
}
