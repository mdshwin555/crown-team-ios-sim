import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../theme/app_colors.dart';

/// Red unread counter ("9+" past nine). Renders nothing at zero.
class CountBadge extends StatelessWidget {
  const CountBadge({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();
    return Container(
      constraints: BoxConstraints(minWidth: 18.r),
      height: 18.r,
      padding: EdgeInsets.symmetric(horizontal: 5.r),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.danger,
        borderRadius: BorderRadius.circular(9.r),
        border: Border.all(color: Theme.of(context).colorScheme.surface, width: 1.5),
      ),
      child: Text(
        count > 9 ? '9+' : '$count',
        style: TextStyle(fontSize: 10.sp, height: 1, fontWeight: FontWeight.w800, color: Colors.white),
      ),
    );
  }
}

/// [child] with a [CountBadge] on its top corner, following [count].
class BadgedIcon extends StatelessWidget {
  const BadgedIcon({super.key, required this.count, required this.child, this.offset = -6});

  final ValueListenable<int> count;
  final Widget child;
  final double offset;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: count,
      builder: (context, value, _) => Stack(
        clipBehavior: Clip.none,
        children: [
          child,
          if (value > 0)
            PositionedDirectional(
              top: offset.r,
              end: offset.r,
              child: IgnorePointer(child: CountBadge(count: value)),
            ),
        ],
      ),
    );
  }
}
