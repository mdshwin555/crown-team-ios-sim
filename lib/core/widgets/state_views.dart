import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';

import '../assets/app_images.dart';
import '../theme/app_colors.dart';

class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          if (message != null) ...[
            SizedBox(height: 14.h),
            Text(message!, style: TextStyle(fontSize: 13.sp, color: AppColors.textSecondary)),
          ],
        ],
      ),
    );
  }
}

/// Empty and error states share one look.
///
/// As a page body it scrolls by itself, so it works inside RefreshIndicator
/// (pull to retry). Inside a list or sliver that already scrolls, pass
/// `scrollable: false`: it is then a plain centred block. A LayoutBuilder there
/// would break SliverFillRemaining, which measures its child's height.
class MessageView extends StatelessWidget {
  const MessageView({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    this.iconColor,
    this.scrollable = true,
    this.image,
  });

  const MessageView.error({
    super.key,
    required String message,
    VoidCallback? onRetry,
    this.scrollable = true,
  })  : icon = Iconsax.wifi_square,
        title = message,
        subtitle = null,
        actionLabel = onRetry == null ? null : 'إعادة المحاولة',
        onAction = onRetry,
        iconColor = AppColors.danger,
        // The crying tooth (as in "no tasks"), never a bare error icon.
        image = AppImages.emptyTasks;

  final IconData icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color? iconColor;
  final bool scrollable;

  /// An illustration shown instead of [icon].
  final String? image;

  @override
  Widget build(BuildContext context) {
    final body = Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 32.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (image != null)
              Image.asset(image!, height: 150.h)
            else
              Icon(icon, size: 56.r, color: iconColor ?? AppColors.muted),
            SizedBox(height: 14.h),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 16.sp, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.onSurface),
            ),
            if (subtitle != null) ...[
              SizedBox(height: 6.h),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.sp, color: AppColors.textSecondary, height: 1.5),
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              SizedBox(height: 16.h),
              FilledButton.tonal(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
    if (!scrollable) return body;

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight.isFinite ? constraints.maxHeight : 0),
          child: body,
        ),
      ),
    );
  }
}
