import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/assets/app_images.dart';
import '../../../core/config/platform_features.dart';
import '../../../core/di/injection.dart';
import '../../../core/session/session_cubit.dart';
import '../../../core/state/simple_cubits.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_buttons.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  static List<(String, String, String)> get _pages => [
    if (PlatformFeatures.freeContentOnly)
      (
        AppImages.doctors,
        'نظّم دراستك وتعلّم كل يوم',
        'اقرأ المواد المجانية المتاحة، ودوّن ملاحظاتك، ونظّم مهام الدراسة والمراجعة في مكان واحد.',
      )
    else
      (
        AppImages.onboarding1,
        'امسح الـQR... وابدأ التعلّم فوراً',
        'رمز الـQR الخاص بك هو تذكرتك للدخول إلى جميع الدورات والمحتوى الذي اشتركت به. كل ما تحتاجه لتبدأ التعلم في مكان واحد—سريع، آمن',
      ),
    (
      AppImages.onboarding2,
      'لا تفوّت أي درس بعد اليوم',
      'حدد مواعيد دراستك ودع التذكيرات تعمل لأجلك. سيصلك تنبيه في الوقت الذي يناسبك لتبدأ درسك بتركيز تام، دون أي تأخير.',
    ),
    if (PlatformFeatures.freeContentOnly)
      (
        AppImages.onboarding3,
        'راجع ملاحظاتك بسهولة',
        'اقرأ ملفات المحاضرات المجانية، وأضف التظليل والملاحظات، وحدد وقتاً للعودة إلى صفحاتك المهمة.',
      )
    else
      (
        AppImages.onboarding3,
        'تدرّب بذكاء… واجتز امتحاناتك بثقة',
        'حلّ أسئلة الامتحانات الجامعية بصيغة اختيار من متعدد مع تصحيح فوري وشروحات تفصيلية لكل إجابة. افهم سبب الخطأ، وطوّر مهاراتك خطوة بخطوة نحو النجاح.',
      ),
  ];

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => OnboardingCubit(),
      child: BlocBuilder<OnboardingCubit, int>(
        builder: (context, page) {
          final cubit = context.read<OnboardingCubit>();
          final finish = sl<SessionCubit>().finishOnboarding;

          return Scaffold(
            backgroundColor: Colors.white,
            body: SafeArea(
              child: Column(
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      onPressed: finish,
                      child: Text(
                        'تخطي',
                        style: TextStyle(fontSize: 15.sp, color: AppColors.textSecondary),
                      ),
                    ),
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: cubit.pageController,
                      onPageChanged: cubit.onPageChanged,
                      itemCount: _pages.length,
                      itemBuilder: (_, i) =>
                          _OnboardingPage(image: _pages[i].$1, title: _pages[i].$2, body: _pages[i].$3),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      _pages.length,
                      (i) => AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: EdgeInsets.symmetric(horizontal: 4.w),
                        width: i == page ? 26.w : 8.w,
                        height: 8.h,
                        decoration: BoxDecoration(
                          color: i == page ? AppColors.primary : AppColors.border,
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(24.w, 24.h, 24.w, 24.h),
                    child: AppButton(
                      label: cubit.isLast ? 'ابدأ الآن' : 'التالي',
                      onPressed: cubit.isLast ? finish : cubit.next,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({required this.image, required this.title, required this.body});

  final String image;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: 28.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 20.h),
          Center(
            child: Image.asset(image, height: 300.h, fit: BoxFit.contain),
          ),
          SizedBox(height: 28.h),
          Text(
            title,
            style: TextStyle(fontSize: 21.sp, fontWeight: FontWeight.w800, color: AppColors.primary),
          ),
          SizedBox(height: 14.h),
          Text(
            body,
            style: TextStyle(fontSize: 15.sp, color: AppColors.textSecondary, height: 1.7),
          ),
        ],
      ),
    );
  }
}
