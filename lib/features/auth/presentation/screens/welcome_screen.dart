import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_images.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/session/session_cubit.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_buttons.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: 32.w),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(height: 24.h),
                  Image.asset(AppImages.welcome, height: 260.h, fit: BoxFit.contain),
                  SizedBox(height: 32.h),
                  Image.asset(AppImages.logoFull, height: 110.h, fit: BoxFit.contain),
                  SizedBox(height: 40.h),
                  AppButton(label: 'تسجيل الدخول', onPressed: () => context.push(Routes.login)),
                  SizedBox(height: 14.h),
                  AppOutlinedButton(label: 'إنشاء حساب', onPressed: () => context.push(Routes.register)),
                  SizedBox(height: 18.h),
                  TextButton(
                    onPressed: sl<SessionCubit>().continueAsGuest,
                    child: Text(
                      'متابعة كزائر',
                      style: TextStyle(
                        fontSize: 14.sp,
                        color: AppColors.textSecondary,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                  SizedBox(height: 16.h),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
