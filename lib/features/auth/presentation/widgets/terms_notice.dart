import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/routes.dart';
import '../../../../core/theme/app_colors.dart';

/// "By continuing you agree to the terms and the privacy policy", with links.
/// Shared by the login and register screens.
class TermsNotice extends StatelessWidget {
  const TermsNotice({super.key, required this.action});

  final String action;

  @override
  Widget build(BuildContext context) {
    final base = TextStyle(fontSize: 13.sp, color: AppColors.textSecondary, height: 1.6);
    final link = base.copyWith(color: AppColors.primary, fontWeight: FontWeight.w700, decoration: TextDecoration.underline);

    // WidgetSpans instead of TapGestureRecognizers, which a stateless widget
    // could never dispose.
    InlineSpan linkSpan(String text, String route) => WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: GestureDetector(onTap: () => context.push(route), child: Text(text, style: link)),
        );

    return Text.rich(
      TextSpan(
        style: base,
        children: [
          TextSpan(text: 'بالضغط على $action فإنك توافق على '),
          linkSpan('الشروط والأحكام', Routes.terms),
          const TextSpan(text: ' و'),
          linkSpan('سياسة الخصوصية', Routes.privacy),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}
