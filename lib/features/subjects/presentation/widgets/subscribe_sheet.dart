import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/config/platform_features.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../cubit/subjects_cubit.dart';
import '../cubit/subscribe_cubit.dart';

/// Returns true when the student subscribed.
Future<bool?> showSubscribeSheet(BuildContext context, {required int subjectId, required String subjectTitle}) {
  if (!PlatformFeatures.courseActivation) return Future.value(false);
  // Transparent route background: the sheet draws its own card so the icon
  // can sit half above it.
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    // The theme's drag handle would sit above the icon, inside the route.
    showDragHandle: false,
    builder: (_) => BlocProvider(
      create: (_) => SubscribeCubit(sl(), subjectId),
      child: _SubscribeSheet(subjectTitle: subjectTitle),
    ),
  );
}

/// A ticket icon floating half above the sheet, the subject's name, then the
/// code in a big field, "تفعيل الاشتراك" with a QR scan button beside it.
/// When in-app subscribing is off, a Telegram button instead.
class _SubscribeSheet extends StatelessWidget {
  const _SubscribeSheet({required this.subjectTitle});

  final String subjectTitle;

  Future<void> _openTelegram() async {
    final app = Uri.parse('tg://resolve?domain=${AppConfig.telegramHandle}');
    final web = Uri.parse('https://t.me/${AppConfig.telegramHandle}');
    if (!await launchUrl(app, mode: LaunchMode.externalApplication)) {
      await launchUrl(web, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SubscribeCubit, SubscribeState>(
      listener: (context, state) {
        if (state.error != null) AppFeedback.error(state.error!);
        if (state.step == SubscribeStep.done) {
          final subjects = sl<SubjectsCubit>();
          subjects.markSubscribed(context.read<SubscribeCubit>().subjectId);
          subjects.load();
          AppFeedback.success(state.message ?? 'تم الاشتراك بنجاح');
          Navigator.of(context).pop(true);
        }
      },
      builder: (context, state) {
        final cubit = context.read<SubscribeCubit>();
        final submitting = state.step == SubscribeStep.submitting;
        final disabled = state.step == SubscribeStep.paymentDisabled;

        final iconSize = 104.r;
        return Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            Container(
              margin: EdgeInsets.only(top: iconSize / 2),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
              ),
              padding: EdgeInsets.fromLTRB(
                20.w,
                iconSize / 2 + 12.h,
                20.w,
                MediaQuery.viewInsetsOf(context).bottom + 20.h,
              ),
              child: SafeArea(
                top: false,
                child: Skeletonizer(
                  enabled: state.step == SubscribeStep.checkingPayment,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'الاشتراك في المادة',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        subjectTitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 19.sp, height: 1.35, fontWeight: FontWeight.w800),
                      ),
                      SizedBox(height: 20.h),
                      if (disabled) ...[
                        Text(
                          'الاشتراك من داخل التطبيق غير مفعّل حالياً',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w800),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          'تواصل معنا على تيليغرام للحصول على الاشتراك',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13.sp, color: AppColors.textSecondary),
                        ),
                        SizedBox(height: 16.h),
                        FilledButton.icon(
                          onPressed: _openTelegram,
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF229ED9),
                            padding: EdgeInsets.symmetric(vertical: 14.h),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14.r)),
                          ),
                          icon: Icon(Iconsax.send_2, size: 20.r),
                          label: Text(
                            'تيليغرام @${AppConfig.telegramHandle}',
                            style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ] else ...[
                        _CodeField(controller: cubit.codeController, enabled: !submitting, onSubmitted: cubit.submit),
                        SizedBox(height: 8.h),
                        Text(
                          'الكود مطبوع على بطاقة الاشتراك، أو امسح رمز الـQR.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12.sp, color: AppColors.textSecondary),
                        ),
                        SizedBox(height: 18.h),
                        Row(
                          children: [
                            Expanded(
                              child: AppButton(label: 'تفعيل الاشتراك', loading: submitting, onPressed: cubit.submit),
                            ),
                            SizedBox(width: 10.w),
                            _ScanButton(
                              onTap: submitting
                                  ? null
                                  : () async {
                                      final code = await context.push<String>(Routes.scan);
                                      if (code != null && code.trim().isNotEmpty) {
                                        cubit.submit(code.trim());
                                      }
                                    },
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            // Half outside the sheet, half inside it.
            Container(
              width: iconSize,
              height: iconSize,
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
                border: Border.all(color: Theme.of(context).colorScheme.surface, width: 6),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.3),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(Iconsax.ticket_star, color: Colors.white, size: 46.r),
            ),
          ],
        );
      },
    );
  }
}

/// A big centred code field: spaced capitals, paste button at the end.
class _CodeField extends StatelessWidget {
  const _CodeField({required this.controller, required this.enabled, required this.onSubmitted});

  final TextEditingController controller;
  final bool enabled;
  final Future<void> Function([String?]) onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      enabled: enabled,
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      textCapitalization: TextCapitalization.characters,
      textInputAction: TextInputAction.done,
      autocorrect: false,
      enableSuggestions: false,
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
        TextInputFormatter.withFunction((_, value) => value.copyWith(text: value.text.toUpperCase())),
      ],
      onSubmitted: (_) => onSubmitted(),
      style: TextStyle(fontSize: 20.sp, fontWeight: FontWeight.w800, letterSpacing: 3, color: AppColors.primaryDark),
      decoration: InputDecoration(
        hintText: 'كود الاشتراك',
        hintStyle: TextStyle(fontSize: 15.sp, letterSpacing: 0, fontWeight: FontWeight.w600, color: AppColors.muted),
        contentPadding: EdgeInsets.symmetric(vertical: 16.h, horizontal: 12.w),
        prefixIcon: const SizedBox(width: 48),
        suffixIcon: IconButton(
          tooltip: 'لصق',
          icon: Icon(Iconsax.clipboard_text, color: AppColors.primary, size: 20.r),
          onPressed: () async {
            final data = await Clipboard.getData(Clipboard.kTextPlain);
            final text = data?.text?.replaceAll(RegExp('[^A-Za-z0-9]'), '').toUpperCase();
            if (text != null && text.isNotEmpty) controller.text = text;
          },
        ),
      ),
    );
  }
}

class _ScanButton extends StatelessWidget {
  const _ScanButton({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14.r);
    return Material(
      color: AppColors.primary.withValues(alpha: 0.1),
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: SizedBox.square(
          dimension: 52.h,
          child: Icon(Iconsax.scan_barcode, color: AppColors.primary, size: 24.r),
        ),
      ),
    );
  }
}
