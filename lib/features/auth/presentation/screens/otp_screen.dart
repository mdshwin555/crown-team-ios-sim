import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:pinput/pinput.dart';

import '../../../../core/assets/app_images.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../data/auth_repository.dart';
import '../cubit/otp_cubit.dart';

class OtpScreen extends StatelessWidget {
  const OtpScreen({super.key, required this.request});

  final OtpRequest request;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => OtpCubit(repository: sl(), session: sl(), request: request),
      child: BlocConsumer<OtpCubit, OtpState>(
        listener: (context, state) {
          if (state.error != null) AppFeedback.error(state.error!);
          if (state.info != null) AppFeedback.success(state.info!);
        },
        builder: (context, state) {
          final cubit = context.read<OtpCubit>();
          final pinTheme = PinTheme(
            width: 56.r,
            height: 60.r,
            textStyle: TextStyle(fontSize: 22.sp, fontWeight: FontWeight.w800, color: AppColors.primary),
            decoration: BoxDecoration(
              color: const Color(0xFFF6F6F6),
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(color: AppColors.border),
            ),
          );

          return Scaffold(
            backgroundColor: Colors.white,
            appBar: AppBar(),
            body: SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 24.w),
                child: Column(
                  children: [
                    Image.asset(AppImages.mail, height: 220.h),
                    SizedBox(height: 20.h),
                    Text('أدخل رمز التحقق', style: TextStyle(fontSize: 21.sp, fontWeight: FontWeight.w800, color: AppColors.primary)),
                    SizedBox(height: 8.h),
                    Text(
                      request.smsSent ? 'أرسلنا رمزاً من ${OtpCubit.length} أرقام إلى' : 'تعذّر إرسال الرسالة. اطلب رمزاً جديداً أو تواصل مع الدعم.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14.sp, color: AppColors.textSecondary),
                    ),
                    if (request.smsSent)
                      Text(request.phone, textDirection: TextDirection.ltr, style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w700)),
                    SizedBox(height: 28.h),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Pinput(
                        length: OtpCubit.length,
                        controller: cubit.pinController,
                        focusNode: cubit.focusNode,
                        autofocus: true,
                        defaultPinTheme: pinTheme,
                        focusedPinTheme: pinTheme.copyBorderWith(border: Border.all(color: AppColors.primary, width: 1.6)),
                        onCompleted: (_) => cubit.verify(),
                      ),
                    ),
                    SizedBox(height: 32.h),
                    AppButton(label: 'تأكيد', loading: state.verifying, onPressed: cubit.verify),
                    SizedBox(height: 18.h),
                    if (state.canResend)
                      TextButton(onPressed: cubit.resend, child: const Text('إعادة إرسال الرمز'))
                    else
                      Text(
                        state.resending ? 'جارٍ الإرسال…' : 'يمكنك طلب رمز جديد بعد ${state.secondsLeft} ثانية',
                        style: TextStyle(fontSize: 13.sp, color: AppColors.textSecondary),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
