import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';

import '../../../core/assets/app_images.dart';
import '../../../core/di/injection.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/count_badge.dart';
import '../../chat/data/chat_unread.dart';

/// Bottom navigation with the raised home button in the middle.
/// Branch indexes: 0 settings, 1 my lectures, 2 favourites, 3 tasks, 4 home.
class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  static const int homeIndex = 4;

  void _go(int index) => shell.goBranch(index, initialLocation: index == shell.currentIndex);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isHome = shell.currentIndex == homeIndex;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (!isHome) return _go(homeIndex);
        final leave = await AppFeedback.confirm(
          context,
          title: 'تأكيد الخروج',
          message: 'هل تريد الخروج من التطبيق؟',
          confirmLabel: 'خروج',
          destructive: true,
        );
        if (leave) await SystemNavigator.pop();
      },
      child: Scaffold(
        body: shell,
        extendBody: true,
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        floatingActionButton: GestureDetector(
          onTap: () => _go(homeIndex),
          child: Container(
            width: 70.r,
            height: 70.r,
            padding: EdgeInsets.all(5.r),
            decoration: BoxDecoration(shape: BoxShape.circle, color: scheme.surface),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isHome ? AppColors.primary : AppColors.primary.withValues(alpha: 0.75),
                boxShadow: [
                  BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.35), blurRadius: 14, offset: const Offset(0, 6))
                ],
              ),
              child: Padding(
                padding: EdgeInsets.all(15.r),
                child: Image.asset(AppImages.logoMark, color: Colors.white),
              ),
            ),
          ),
        ),
        bottomNavigationBar: BottomAppBar(
          height: 68.h,
          color: scheme.surface,
          elevation: 12,
          shadowColor: Colors.black26,
          shape: const CircularNotchedRectangle(),
          notchMargin: 6,
          padding: EdgeInsets.zero,
          child: Row(
            children: [
              _NavItem(
                  icon: Iconsax.setting_2,
                  label: 'الإعدادات',
                  selected: shell.currentIndex == 0,
                  onTap: () => _go(0),
                  // Unread replies from the administration: the chat lives in settings.
                  badge: sl<ChatUnread>().count),
              _NavItem(icon: Iconsax.book, label: 'محاضراتي', selected: shell.currentIndex == 1, onTap: () => _go(1)),
              SizedBox(width: 72.w),
              _NavItem(icon: Iconsax.heart, label: 'المفضلة', selected: shell.currentIndex == 2, onTap: () => _go(2)),
              _NavItem(
                  icon: Iconsax.task_square, label: 'المهام', selected: shell.currentIndex == 3, onTap: () => _go(3)),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.icon, required this.label, required this.selected, required this.onTap, this.badge});

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final ValueListenable<int>? badge;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : const Color(0xFFB0B8BF);
    return Expanded(
      child: InkResponse(
        onTap: onTap,
        // Scales down instead of overflowing when the bar gets short
        // (split-screen; overflowed by 1.2 px on a Galaxy A55). Center keeps
        // the whole cell tappable.
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                badge == null
                    ? Icon(icon, color: color, size: selected ? 25.r : 23.r)
                    : BadgedIcon(count: badge!, child: Icon(icon, color: color, size: selected ? 25.r : 23.r)),
                SizedBox(height: 3.h),
                Text(label,
                    style: TextStyle(
                        fontSize: 11.sp, color: color, fontWeight: selected ? FontWeight.w800 : FontWeight.w600)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
