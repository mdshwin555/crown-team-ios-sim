import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../data/task.dart';
import '../cubit/task_form_cubit.dart';
import '../cubit/tasks_cubit.dart';

/// New task / edit task: a preview card of the task on top that follows
/// every change, then the fields. Day, time and reminder open iPhone-style
/// wheels in a bottom sheet.
class TaskFormScreen extends StatelessWidget {
  const TaskFormScreen({super.key, this.existing});

  final StudyTask? existing;

  static String reminderLabel(int? minutes) {
    if (minutes == null) return 'بدون تذكير';
    if (minutes < 60) return 'قبل $minutes ${minutes <= 10 ? 'دقائق' : 'دقيقة'}';
    if (minutes < 1440) {
      final hours = minutes ~/ 60;
      return switch (hours) { 1 => 'قبل ساعة', 2 => 'قبل ساعتين', _ => 'قبل $hours ساعات' };
    }
    return 'قبل يوم';
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => TaskFormCubit(sl<TasksCubit>(), existing: existing),
      child: BlocConsumer<TaskFormCubit, TaskFormState>(
        listener: (context, state) {
          if (state.error != null) AppFeedback.error(state.error!);
          if (state.saved) {
            AppFeedback.success(existing == null ? 'تمت إضافة المهمة' : 'تم تحديث المهمة');
            context.pop();
          }
        },
        builder: (context, state) {
          final cubit = context.read<TaskFormCubit>();
          return Scaffold(
            appBar: AppBar(title: Text(cubit.isEdit ? 'تعديل المهمة' : 'مهمة جديدة')),
            body: SafeArea(
              child: Form(
                key: cubit.formKey,
                child: ListView(
                  padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 20.h),
                  children: [
                    ListenableBuilder(
                      listenable: Listenable.merge([cubit.titleController, cubit.descriptionController]),
                      builder: (context, _) => _Preview(
                        state: state,
                        title: cubit.titleController.text.trim(),
                        description: cubit.descriptionController.text.trim(),
                      ),
                    ),
                    SizedBox(height: 18.h),
                    AppTextField(
                      controller: cubit.titleController,
                      label: 'عنوان المهمة',
                      hint: 'مثال: مراجعة محاضرة المداواة',
                      maxLength: 255,
                      validator: (v) => (v == null || v.trim().length < 3) ? 'العنوان 3 أحرف على الأقل' : null,
                    ),
                    AppTextField(
                      controller: cubit.descriptionController,
                      label: 'شرح المهمة',
                      maxLines: 3,
                      maxLength: 1000,
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'شرح المهمة مطلوب' : null,
                    ),
                    SizedBox(height: 4.h),
                    _PickerField(
                      icon: Iconsax.calendar_1,
                      value: Formatters.longDate(state.day),
                      onTap: () => _pickDay(context, cubit, state),
                    ),
                    SizedBox(height: 10.h),
                    Row(
                      children: [
                        Expanded(
                          child: _PickerField(
                            icon: Iconsax.clock,
                            value: Formatters.time(state.scheduledAt),
                            onTap: () => _pickTime(context, cubit, state),
                          ),
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: _PickerField(
                            icon: Iconsax.notification,
                            value: reminderLabel(state.reminderMinutes),
                            onTap: () => _pickReminder(context, cubit, state),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 18.h),
                    Text('اللون', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700)),
                    SizedBox(height: 10.h),
                    Wrap(
                      spacing: 12.w,
                      runSpacing: 10.h,
                      children: [
                        for (final hex in StudyTask.palette)
                          _ColorDot(
                            color: StudyTask.parseColor(hex),
                            selected: state.color.toUpperCase() == hex,
                            onTap: () => cubit.setColor(hex),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            // Pinned at the bottom, above the keyboard when it is open.
            bottomNavigationBar: SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 12.h + MediaQuery.viewInsetsOf(context).bottom),
                child: AppButton(
                  label: cubit.isEdit ? 'حفظ التعديلات' : 'إضافة المهمة',
                  loading: state.saving,
                  onPressed: cubit.save,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _pickDay(BuildContext context, TaskFormCubit cubit, TaskFormState state) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var picked = state.day.isBefore(today) ? today : DateTime(state.day.year, state.day.month, state.day.day);
    final ok = await _showWheelSheet(
      context,
      title: 'اليوم',
      wheel: CupertinoDatePicker(
        mode: CupertinoDatePickerMode.date,
        initialDateTime: picked,
        minimumDate: today,
        maximumDate: today.add(const Duration(days: 365)),
        onDateTimeChanged: (d) {
          picked = d;
          HapticFeedback.selectionClick();
        },
      ),
    );
    if (ok) cubit.setDay(picked);
  }

  Future<void> _pickTime(BuildContext context, TaskFormCubit cubit, TaskFormState state) async {
    var picked = DateTime(2000, 1, 1, state.hour, state.minute);
    final ok = await _showWheelSheet(
      context,
      title: 'الوقت',
      wheel: CupertinoDatePicker(
        mode: CupertinoDatePickerMode.time,
        initialDateTime: picked,
        onDateTimeChanged: (d) {
          picked = d;
          HapticFeedback.selectionClick();
        },
      ),
    );
    if (ok) cubit.setTime(picked.hour, picked.minute);
  }

  Future<void> _pickReminder(BuildContext context, TaskFormCubit cubit, TaskFormState state) async {
    final options = <int?>[null, ...TaskFormCubit.reminderOptions];
    var index = options.indexOf(state.reminderMinutes).clamp(0, options.length - 1);
    final ok = await _showWheelSheet(
      context,
      title: 'التذكير',
      wheel: CupertinoPicker(
        itemExtent: 40.h,
        scrollController: FixedExtentScrollController(initialItem: index),
        onSelectedItemChanged: (i) {
          index = i;
          HapticFeedback.selectionClick();
        },
        children: [
          for (final m in options) Center(child: Text(reminderLabel(m), style: TextStyle(fontSize: 17.sp))),
        ],
      ),
    );
    if (ok) cubit.setReminder(options[index]);
  }

  /// A bottom sheet with a title, a "تم" button and a wheel. True on "تم".
  static Future<bool> _showWheelSheet(BuildContext context, {required String title, required Widget wheel}) async {
    final done = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 12.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(child: Text(title, style: TextStyle(fontSize: 17.sp, fontWeight: FontWeight.w800))),
                  TextButton(
                    onPressed: () => Navigator.of(sheet).pop(true),
                    child: Text('تم', style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
              SizedBox(height: 220.h, child: wheel),
            ],
          ),
        ),
      ),
    );
    return done ?? false;
  }
}

/// How the task will look: its colour, day and time, title, description and
/// reminder, updated as the form changes.
class _Preview extends StatelessWidget {
  const _Preview({required this.state, required this.title, required this.description});

  final TaskFormState state;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final color = StudyTask.parseColor(state.color);
    final dark = ThemeData.estimateBrightnessForColor(color) == Brightness.dark;
    final ink = dark ? Colors.white : const Color(0xFF1E1E1E);
    final soft = ink.withValues(alpha: 0.7);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20.r)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Iconsax.calendar_1, size: 14.r, color: soft),
              SizedBox(width: 5.w),
              Text(
                '${Formatters.dayName(state.day)} ${state.day.day} ${Formatters.monthName(state.day)} · ${Formatters.time(state.scheduledAt)}',
                style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w600, color: soft),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Text(
            title.isEmpty ? 'عنوان المهمة' : title,
            style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.w800, color: title.isEmpty ? soft : ink),
          ),
          if (description.isNotEmpty) ...[
            SizedBox(height: 4.h),
            Text(description, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.sp, color: soft)),
          ],
          if (state.reminderMinutes != null) ...[
            SizedBox(height: 10.h),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 3.h),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(20.r)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Iconsax.notification, size: 12.r, color: const Color(0xFF1E1E1E)),
                  SizedBox(width: 4.w),
                  Text(TaskFormScreen.reminderLabel(state.reminderMinutes),
                      style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w700, color: const Color(0xFF1E1E1E))),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A tappable field showing the current value with its icon.
class _PickerField extends StatelessWidget {
  const _PickerField({required this.icon, required this.value, required this.onTap});

  final IconData icon;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14.r);
    return Material(
      color: Theme.of(context).inputDecorationTheme.fillColor ?? AppColors.primarySoft,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
          child: Row(
            children: [
              Icon(icon, size: 18.r, color: AppColors.primary),
              SizedBox(width: 8.w),
              Expanded(
                // Whole value, shrinking a little if the space is tight.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(value, maxLines: 1, style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700)),
                ),
              ),
              Icon(Icons.keyboard_arrow_down_rounded, size: 20.r, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({required this.color, required this.selected, required this.onTap});

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 34.r,
        height: 34.r,
        padding: EdgeInsets.all(3.r),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: selected ? AppColors.primary : Colors.transparent, width: 2.4),
        ),
        child: DecoratedBox(decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      ),
    );
  }
}
