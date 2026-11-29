import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';

import '../../../core/di/injection.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_text_field.dart';
import 'cubit/review_form_cubit.dart';

/// "إضافة ورقة مراجعة" while reading a lecture.
Future<void> showReviewFormSheet(BuildContext context, {required int lectureId, required String lectureTitle}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => BlocProvider(
      create: (_) => ReviewFormCubit(sl(), lectureId: lectureId, lectureTitle: lectureTitle),
      child: const _ReviewForm(),
    ),
  );
}

class _ReviewForm extends StatelessWidget {
  const _ReviewForm();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ReviewFormCubit, ReviewFormState>(
      listener: (context, state) {
        if (state.error != null) AppFeedback.error(state.error!);
        // Saved: the sheet just closes, no snackbar.
        if (state.saved) Navigator.of(context).pop();
      },
      builder: (context, state) {
        final cubit = context.read<ReviewFormCubit>();
        return Padding(
          padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, MediaQuery.viewInsetsOf(context).bottom + 20.h),
          child: Form(
            key: cubit.formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('ورقة مراجعة', textAlign: TextAlign.center, style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.w800)),
                  SizedBox(height: 16.h),
                  AppTextField(
                    controller: cubit.titleController,
                    label: 'العنوان',
                    maxLength: 255,
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'العنوان مطلوب' : null,
                  ),
                  AppTextField(controller: cubit.descriptionController, label: 'ماذا تريد أن تراجع؟ (اختياري)', maxLines: 3),
                  SizedBox(height: 14.h),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Iconsax.calendar_1, color: AppColors.primary),
                    title: Text('موعد المراجعة', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700)),
                    subtitle: Text(Formatters.date(state.reviewAt)),
                    trailing: const Icon(Icons.edit_calendar_outlined),
                    onTap: () async {
                      final now = DateTime.now();
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: state.reviewAt,
                        firstDate: now,
                        lastDate: now.add(const Duration(days: 365)),
                      );
                      if (picked != null) cubit.setDate(picked);
                    },
                  ),
                  SizedBox(height: 12.h),
                  AppButton(label: 'حفظ', loading: state.saving, onPressed: cubit.save),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
