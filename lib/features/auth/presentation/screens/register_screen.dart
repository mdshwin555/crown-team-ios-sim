import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/phone_number.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../cubit/register_cubit.dart';
import '../widgets/terms_notice.dart';

class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => RegisterCubit(sl()),
      child: BlocConsumer<RegisterCubit, RegisterState>(
        listener: (context, state) {
          if (state.error != null) AppFeedback.error(state.error!);
          if (state.otpRequest != null) context.push(Routes.otp, extra: state.otpRequest);
        },
        builder: (context, state) {
          final cubit = context.read<RegisterCubit>();
          return Scaffold(
            backgroundColor: Colors.white,
            appBar: AppBar(title: const Text('إنشاء حساب')),
            body: SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(24.w, 8.h, 24.w, 24.h),
                child: Form(
                  key: cubit.formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'أنشئ حسابك برقم هاتفك، وسيصلك رمز تحقق برسالة نصية.',
                        style: TextStyle(fontSize: 14.sp, color: AppColors.textSecondary, height: 1.6),
                      ),
                      SizedBox(height: 22.h),
                      AppTextField(
                        controller: cubit.nameController,
                        label: 'الاسم الكامل',
                        hint: 'الاسم الثلاثي',
                        icon: Iconsax.user,
                        textInputAction: TextInputAction.next,
                        validator: (v) => (v == null || v.trim().length < 3) ? 'أدخل اسمك الكامل' : null,
                      ),
                      SizedBox(height: 16.h),
                      AppTextField(
                        controller: cubit.phoneController,
                        label: 'رقم الهاتف',
                        hint: '09XXXXXXXX',
                        icon: Iconsax.mobile,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        textDirection: TextDirection.ltr,
                        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]'))],
                        validator: PhoneNumber.validate,
                      ),
                      SizedBox(height: 16.h),
                      Text('تاريخ الميلاد (اختياري)', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700)),
                      SizedBox(height: 8.h),
                      _DobField(
                        value: state.dob,
                        onPick: () async {
                          final now = DateTime.now();
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: state.dob ?? DateTime(now.year - 20),
                            firstDate: DateTime(1950),
                            lastDate: DateTime(now.year - 10, 12, 31),
                          );
                          if (picked != null) cubit.setDob(picked);
                        },
                      ),
                      SizedBox(height: 16.h),
                      AppTextField(
                        controller: cubit.universityController,
                        label: 'اسم الجامعة (اختياري)',
                        hint: 'مثال: جامعة دمشق',
                        icon: Iconsax.building_3,
                        textInputAction: TextInputAction.done,
                      ),
                      SizedBox(height: 28.h),
                      AppButton(label: 'إنشاء حساب', loading: state.submitting, onPressed: cubit.submit),
                      SizedBox(height: 16.h),
                      const Center(child: TermsNotice(action: 'إنشاء حساب')),
                      Center(
                        child: TextButton(
                          onPressed: () => context.pushReplacement(Routes.login),
                          child: Text.rich(
                            TextSpan(
                              text: 'لديك حساب؟ ',
                              style: TextStyle(fontSize: 14.sp, color: AppColors.textSecondary),
                              children: const [
                                TextSpan(text: 'تسجيل الدخول', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800)),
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

class _DobField extends StatelessWidget {
  const _DobField({required this.value, required this.onPick});

  final DateTime? value;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPick,
      borderRadius: BorderRadius.circular(14.r),
      child: InputDecorator(
        decoration: InputDecoration(prefixIcon: Icon(Iconsax.calendar_1, size: 20.r, color: AppColors.primary)),
        child: Text(
          value == null ? 'اختر التاريخ' : Formatters.date(value!),
          style: TextStyle(fontSize: 15.sp, color: value == null ? AppColors.muted : null),
        ),
      ),
    );
  }
}
