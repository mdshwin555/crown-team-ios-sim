import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../data/volunteer_note.dart';
import '../cubit/add_note_cubit.dart';

/// "إضافة ملاحظة": page (pre-filled with the page being read), kind of
/// change, and the text. Goes straight to the admin's "ملاحظات المتطوعين".
Future<void> showAddNoteSheet(BuildContext context, {required int lectureId, required int currentPage, required int pageCount}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => BlocProvider(
      create: (_) => AddNoteCubit(sl(), lectureId: lectureId, currentPage: currentPage, pageCount: pageCount),
      child: const _AddNoteSheet(),
    ),
  );
}

class _AddNoteSheet extends StatelessWidget {
  const _AddNoteSheet();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AddNoteCubit, AddNoteState>(
      listener: (context, state) {
        if (state.error != null) AppFeedback.error(state.error!);
        if (state.sent) Navigator.of(context).pop();
      },
      builder: (context, state) {
        final cubit = context.read<AddNoteCubit>();
        return Padding(
          padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, MediaQuery.viewInsetsOf(context).bottom + 20.h),
          child: Form(
            key: cubit.formKey,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('إضافة ملاحظة', textAlign: TextAlign.center, style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.w800)),
                  SizedBox(height: 16.h),
                  Row(
                    children: [
                      Text('رقم الصفحة', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700)),
                      const Spacer(),
                      IconButton.filledTonal(onPressed: () => cubit.changePage(-1), icon: const Icon(Icons.remove)),
                      SizedBox(
                        width: 56.w,
                        child: Text('${state.pageNumber}',
                            textAlign: TextAlign.center, style: TextStyle(fontSize: 20.sp, fontWeight: FontWeight.w800, color: AppColors.primary)),
                      ),
                      IconButton.filledTonal(onPressed: () => cubit.changePage(1), icon: const Icon(Icons.add)),
                    ],
                  ),
                  SizedBox(height: 12.h),
                  Text('نوع التعديل', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700)),
                  SizedBox(height: 8.h),
                  Wrap(
                    spacing: 8.w,
                    runSpacing: 8.h,
                    children: [
                      for (final type in NoteType.values)
                        // Colours set for both states: leaving the unselected
                        // label colour to the theme made it white-on-white.
                        ChoiceChip(
                          label: Text(type.label),
                          selected: state.type == type,
                          onSelected: (_) => cubit.setType(type),
                          showCheckmark: false,
                          backgroundColor: AppColors.primarySoft,
                          selectedColor: AppColors.primary,
                          side: BorderSide(color: AppColors.primary.withValues(alpha: state.type == type ? 1 : 0.25)),
                          labelStyle: TextStyle(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w700,
                            color: state.type == type ? Colors.white : AppColors.primaryDark,
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: 16.h),
                  AppTextField(
                    controller: cubit.bodyController,
                    label: 'الملاحظة',
                    hint: 'اكتب التعديل كما قاله الدكتور…',
                    maxLines: 5,
                    maxLength: 5000,
                    validator: (v) => (v == null || v.trim().length < 2) ? 'اكتب نص الملاحظة' : null,
                  ),
                  SizedBox(height: 12.h),
                  AppButton(label: 'إرسال للإدارة', icon: Iconsax.send_1, loading: state.submitting, onPressed: cubit.submit),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
