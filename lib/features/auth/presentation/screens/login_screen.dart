import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';

import '../../../../core/assets/app_images.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/phone_number.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../cubit/login_cubit.dart';
import '../widgets/terms_notice.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => LoginCubit(sl()),
      child: BlocConsumer<LoginCubit, LoginState>(
        listener: (context, state) {
          if (state.error != null) AppFeedback.error(state.error!);
          if (state.otpRequest != null) context.push(Routes.otp, extra: state.otpRequest);
        },
        builder: (context, state) {
          final cubit = context.read<LoginCubit>();
          return Scaffold(
            backgroundColor: Colors.white,
            appBar: AppBar(),
            body: SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 24.w),
                child: Form(
                  key: cubit.formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(child: Image.asset(AppImages.logoFull, height: 130.h)),
                      SizedBox(height: 28.h),
                      Text('أهلاً بعودتك !', style: TextStyle(fontSize: 22.sp, fontWeight: FontWeight.w800, color: AppColors.primary)),
                      SizedBox(height: 8.h),
                      Text(
                        'سجّل الدخول باستخدام رقم هاتفك، وابدأ رحلتك معنا نحو تجربة سهلة ومميزة',
                        style: TextStyle(fontSize: 14.sp, color: AppColors.textSecondary, height: 1.6),
                      ),
                      SizedBox(height: 28.h),
                      AppTextField(
                        controller: cubit.phoneController,
                        label: 'رقم الهاتف',
                        hint: '09XXXXXXXX',
                        icon: Iconsax.mobile,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.done,
                        textDirection: TextDirection.ltr,
                        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]'))],
                        validator: PhoneNumber.validate,
                        onSubmitted: (_) => cubit.submit(),
                      ),
                      SizedBox(height: 28.h),
                      AppButton(label: 'تسجيل الدخول', loading: state.submitting, onPressed: cubit.submit),
                      SizedBox(height: 18.h),
                      const Center(child: TermsNotice(action: 'تسجيل الدخول')),
                      SizedBox(height: 12.h),
                      Center(
                        child: TextButton(
                          onPressed: () => context.pushReplacement(Routes.register),
                          child: Text.rich(
                            TextSpan(
                              text: 'ليس لديك حساب؟ ',
                              style: TextStyle(fontSize: 14.sp, color: AppColors.textSecondary),
                              children: const [
                                TextSpan(
                                  text: 'إنشاء حساب',
                                  style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
