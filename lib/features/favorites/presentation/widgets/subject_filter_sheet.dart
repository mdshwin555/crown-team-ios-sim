import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../exams/data/exam_models.dart';

/// What the sheet returns: a subject, or null for "all of them". The sheet
/// itself returns null when dismissed without a choice.
class SubjectFilterPick {
  const SubjectFilterPick(this.subject);

  final String? subject;
}

/// Lets the student narrow the favourites to one subject: "كل المواد" and
/// each subject of the saved questions, with how many are saved in it.
Future<SubjectFilterPick?> showSubjectFilterSheet(
  BuildContext context, {
  required List<Question> questions,
  required String? selected,
}) {
  final counts = <String, int>{};
  for (final q in questions) {
    final subject = q.subjectTitle;
    if (subject != null) counts[subject] = (counts[subject] ?? 0) + 1;
  }
  final subjects = counts.keys.toList()..sort();

  return showModalBottomSheet<SubjectFilterPick>(
    context: context,
    // Above the whole app, so it covers the bottom navigation bar.
    useRootNavigator: true,
    isScrollControlled: true,
    builder: (context) => ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.7),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 12.h),
              child: Text('تصفية حسب المادة', style: TextStyle(fontSize: 17.sp, fontWeight: FontWeight.w800)),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
                children: [
                  _Option(
                    label: 'كل المواد',
                    count: questions.length,
                    selected: selected == null,
                    onTap: () => Navigator.of(context).pop(const SubjectFilterPick(null)),
                  ),
                  for (final subject in subjects)
                    _Option(
                      label: subject,
                      count: counts[subject]!,
                      selected: selected == subject,
                      onTap: () => Navigator.of(context).pop(SubjectFilterPick(subject)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Option extends StatelessWidget {
  const _Option({required this.label, required this.count, required this.selected, required this.onTap});

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16.r);
    return Padding(
      padding: EdgeInsets.only(bottom: 8.h),
      child: Material(
        color: selected ? AppColors.primarySoft : Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: selected ? AppColors.primary : AppColors.border, width: selected ? 1.5 : 1),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      color: selected ? AppColors.primary : null,
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                Text('$count',
                    style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
