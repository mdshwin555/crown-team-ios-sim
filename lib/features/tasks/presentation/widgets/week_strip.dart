import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../cubit/tasks_cubit.dart';

/// Seven days starting today as calendar-page cards (the day name on a strip,
/// the date below), in a row that scrolls sideways. Tapping a day selects it
/// in the tasks tab.
class WeekStrip extends StatelessWidget {
  const WeekStrip({super.key, this.onDayTap});

  final ValueChanged<DateTime>? onDayTap;

  /// The first card's day (today); Home shows its [Formatters.longDate] above the strip.
  static DateTime firstDay([DateTime? now]) {
    final today = now ?? DateTime.now();
    return DateTime(today.year, today.month, today.day);
  }

  @override
  Widget build(BuildContext context) {
    final start = firstDay();
    final days = List.generate(7, (i) => DateTime(start.year, start.month, start.day + i));

    return BlocBuilder<TasksCubit, TasksState>(
      buildWhen: (a, b) => a.selectedDay != b.selectedDay,
      builder: (context, state) => SizedBox(
        // Room for the cards' shadow below them.
        height: 88.h,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          padding: EdgeInsets.only(bottom: 8.h),
          itemCount: days.length,
          separatorBuilder: (_, _) => SizedBox(width: 8.w),
          itemBuilder: (context, i) => _DayCard(
            day: days[i],
            selected: days[i] == state.selectedDay,
            onTap: () {
              context.read<TasksCubit>().selectDay(days[i]);
              onDayTap?.call(days[i]);
            },
          ),
        ),
      ),
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({required this.day, required this.selected, required this.onTap});

  final DateTime day;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tint = AppColors.primary.withValues(alpha: 0.12);
    final radius = BorderRadius.circular(16.r);

    return Semantics(
      button: true,
      selected: selected,
      label: '${Formatters.dayName(day)} ${day.day}',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 64.w,
          decoration: BoxDecoration(
            color: selected ? tint : Theme.of(context).colorScheme.surface,
            borderRadius: radius,
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: selected ? 0.18 : 0.07),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Column(
              children: [
                // The strip with the day name: solid on every day (the selected
                // one stands out by its tinted body and the coloured date).
                Container(
                  height: 24.h,
                  width: double.infinity,
                  alignment: Alignment.center,
                  color: AppColors.primary,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 3.w),
                      child: Text(
                        Formatters.shortDayName(day),
                        style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  // Scales down rather than overflowing with a large system font.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${day.day}',
                      style: TextStyle(
                        fontSize: 25.sp,
                        height: 1,
                        fontWeight: FontWeight.w800,
                        color: selected ? AppColors.primary : Theme.of(context).colorScheme.onSurface,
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
  }
}
