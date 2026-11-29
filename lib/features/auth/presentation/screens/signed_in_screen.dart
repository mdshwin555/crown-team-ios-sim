import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_images.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_buttons.dart';

class SignedInScreen extends StatelessWidget {
  const SignedInScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 32.w),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(AppImages.doctors, height: 280.h, fit: BoxFit.contain),
              SizedBox(height: 32.h),
              Text(
                'أهلًا بك! تم تسجيل دخولك بنجاح',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 19.sp, fontWeight: FontWeight.w800, color: AppColors.primary),
              ),
              SizedBox(height: 32.h),
              AppButton(label: 'التالي', onPressed: () => context.go(Routes.home)),
            ],
          ),
        ),
      ),
    );
  }
}
