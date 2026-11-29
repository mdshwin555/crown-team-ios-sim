import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';

import '../../../../core/assets/app_images.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/session/session_cubit.dart';
import '../../../../core/session/session_state.dart';
import '../../../../core/state/resource_cubit.dart';
import '../../../../core/state/simple_cubits.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/widgets/arc_header.dart';
import '../../../../core/widgets/guest_prompt.dart';
import '../../../../core/widgets/state_views.dart';
import '../../data/task.dart';
import '../cubit/tasks_cubit.dart';
import '../widgets/week_strip.dart';

class TasksScreen extends StatelessWidget {
  const TasksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SessionCubit, SessionState>(
      buildWhen: (a, b) => a.status != b.status,
      builder: (context, session) => Scaffold(
        body: Column(
          children: [
            ArcHeader(
              title: 'المهام اليومية',
              trailing: session.isAuthenticated
                  ? IconButton(
                      tooltip: 'مهمة جديدة',
                      onPressed: () => context.push(Routes.taskForm),
                      icon: const Icon(Iconsax.add_square, color: Colors.white),
                    )
                  : null,
            ),
            Expanded(child: session.isAuthenticated ? const _Body() : const GuestPrompt()),
          ],
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TasksCubit, TasksState>(
      builder: (context, state) {
        final cubit = context.read<TasksCubit>();
        if (state.status == LoadStatus.loading || state.status == LoadStatus.initial) return const LoadingView();
        if (state.status == LoadStatus.failure) return MessageView.error(message: state.error!, onRetry: cubit.load);

        final tasks = state.selectedTasks;
        return RefreshIndicator(
          onRefresh: cubit.load,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                // Room under the arc, so the day cards don't touch it.
                padding: EdgeInsets.fromLTRB(16.w, 18.h, 16.w, 14.h),
                sliver: SliverList.list(
                  children: [
                    const WeekStrip(),
                    SizedBox(height: 16.h),
                    Text(
                      // Today needs no date: just "اليوم".
                      state.selectedDay == WeekStrip.firstDay()
                          ? 'اليوم'
                          : '${Formatters.dayName(state.selectedDay)} ${Formatters.date(state.selectedDay)}',
                      style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
              if (tasks.isEmpty)
                // Centred in the room left between the days and the bottom bar.
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: 90.h),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset(AppImages.emptyTasks, height: 170.h),
                          SizedBox(height: 12.h),
                          Text('لا توجد مهام في هذا اليوم',
                              style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w700)),
                          TextButton.icon(
                            onPressed: () => context.push(Routes.taskForm),
                            icon: const Icon(Iconsax.add),
                            label: const Text('أضف مهمة'),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 110.h),
                  sliver: SliverToBoxAdapter(
                    child: BlocProvider(
                      create: (_) => ClockCubit(),
                      // Earliest first (the cubit sorts them), down a timeline.
                      child: Column(
                        children: [
                          for (var i = 0; i < tasks.length; i++)
                            _TimelineEntry(task: tasks[i], last: i == tasks.length - 1),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// One stop on the day's timeline: the time and a dot on a dotted line at
/// the start (the right in Arabic), the task's card beside it.
class _TimelineEntry extends StatelessWidget {
  const _TimelineEntry({required this.task, required this.last});

  final StudyTask task;

  /// The line stops at the last task instead of running past it.
  final bool last;

  @override
  Widget build(BuildContext context) {
    final done = task.isCompleted;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 58.w,
            child: Column(
              children: [
                SizedBox(height: 10.h),
                Text(
                  Formatters.time(task.scheduledAt),
                  maxLines: 1,
                  style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w800, color: AppColors.primary),
                ),
                SizedBox(height: 6.h),
                Container(
                  width: 12.r,
                  height: 12.r,
                  decoration: BoxDecoration(
                    color: done ? AppColors.primary : Theme.of(context).scaffoldBackgroundColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.primary, width: 2),
                  ),
                ),
                Expanded(
                  child: last
                      ? const SizedBox.shrink()
                      : CustomPaint(
                          size: Size(2.w, double.infinity),
                          painter: _DottedLinePainter(AppColors.primary.withValues(alpha: 0.35)),
                        ),
                ),
              ],
            ),
          ),
          SizedBox(width: 6.w),
          Expanded(child: _TaskCard(task: task)),
        ],
      ),
    );
  }
}

class _DottedLinePainter extends CustomPainter {
  const _DottedLinePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    const dash = 3.0, gap = 5.0;
    final x = size.width / 2;
    for (var y = 4.0; y < size.height; y += dash + gap) {
      canvas.drawLine(Offset(x, y), Offset(x, (y + dash).clamp(0, size.height)), paint);
    }
  }

  @override
  bool shouldRepaint(_DottedLinePainter old) => old.color != color;
}

/// One task: a round done button, the title and description, and the time
/// left until it. Tapping it edits it; the three dots offer edit and delete.
class _TaskCard extends StatelessWidget {
  const _TaskCard({required this.task});

  final StudyTask task;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<TasksCubit>();
    final scheme = Theme.of(context).colorScheme;
    final done = task.isCompleted;
    final radius = BorderRadius.circular(20.r);

    return Padding(
      padding: EdgeInsets.only(bottom: 12.h),
      child: Material(
        // A picked colour tints the card; older tasks keep the plain card.
        color: task.hasCustomColor
            ? Color.alphaBlend(StudyTask.parseColor(task.color).withValues(alpha: 0.3), scheme.surface)
            : scheme.surface,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: () => context.push(Routes.taskForm, extra: task),
          child: Padding(
            padding: EdgeInsetsDirectional.fromSTEB(14.w, 14.h, 2.w, 14.h),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DoneButton(
                  done: done,
                  onTap: () async {
                    final error = await cubit.toggle(task);
                    if (error != null) AppFeedback.error(error);
                  },
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        style: TextStyle(
                          fontSize: 15.sp,
                          height: 1.4,
                          fontWeight: FontWeight.w800,
                          color: done ? AppColors.textSecondary : null,
                        ),
                      ),
                      if (task.description.isNotEmpty) ...[
                        SizedBox(height: 2.h),
                        Text(
                          task.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13.sp, height: 1.5, color: AppColors.textSecondary),
                        ),
                      ],
                      // Done: the filled button says it; no countdown.
                      if (!done) ...[
                        SizedBox(height: 10.h),
                        BlocBuilder<ClockCubit, DateTime>(
                          builder: (_, now) => _Countdown(left: task.scheduledAt.difference(now)),
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'خيارات',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.more_vert_rounded, size: 20.r, color: AppColors.textSecondary),
                  onPressed: () => _showTaskActions(context, task),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Time left until the task, its digits rolling down as they change; once
/// past, "انتهى الوقت" in red.
class _Countdown extends StatelessWidget {
  const _Countdown({required this.left});

  final Duration left;

  @override
  Widget build(BuildContext context) {
    if (left.isNegative) {
      return _Pill(
        color: AppColors.danger,
        child: Text('انتهى الوقت',
            style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w800, color: AppColors.danger)),
      );
    }
    return _Pill(
      color: AppColors.primary,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('متبقي', style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
          SizedBox(width: 6.w),
          _RollingText(Formatters.countdown(left)),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(20.r)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Iconsax.timer_1, size: 14.r, color: color),
          SizedBox(width: 6.w),
          child,
        ],
      ),
    );
  }
}

/// "01:20:05" where each digit, when it changes, rolls in from above.
class _RollingText extends StatelessWidget {
  const _RollingText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: 13.sp,
      height: 1.2,
      fontWeight: FontWeight.w900,
      color: AppColors.primary,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < text.length; i++)
            text[i] == ':'
                ? Text(':', style: style)
                : ClipRect(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 350),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, animation) {
                        // The new digit comes down from above; the old one leaves below.
                        final incoming = child.key == ValueKey('$i-${text[i]}');
                        final offset = Tween(begin: Offset(0, incoming ? -1 : 1), end: Offset.zero).animate(animation);
                        return SlideTransition(
                            position: offset, child: FadeTransition(opacity: animation, child: child));
                      },
                      child: Text(text[i], key: ValueKey('$i-${text[i]}'), style: style),
                    ),
                  ),
        ],
      ),
    );
  }
}

/// Round "done" toggle: an empty ring, filled with the app colour and a tick
/// when done.
class _DoneButton extends StatelessWidget {
  const _DoneButton({required this.done, required this.onTap});

  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: done,
      button: true,
      label: done ? 'إلغاء الإنجاز' : 'تمت',
      child: InkResponse(
        onTap: onTap,
        radius: 22.r,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 26.r,
          height: 26.r,
          margin: EdgeInsets.only(top: 1.h),
          decoration: BoxDecoration(
            color: done ? AppColors.primary : Colors.transparent,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.primary.withValues(alpha: done ? 1 : 0.5), width: 2),
          ),
          child: done ? Icon(Icons.check_rounded, size: 16.r, color: Colors.white) : null,
        ),
      ),
    );
  }
}

/// Edit or delete a task, from a sheet above the whole app (it covers the
/// bottom navigation bar).
Future<void> _showTaskActions(BuildContext context, StudyTask task) async {
  final cubit = context.read<TasksCubit>();
  final action = await showModalBottomSheet<_TaskAction>(
    context: context,
    useRootNavigator: true,
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(12.w, 0, 12.w, 12.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SheetAction(
              icon: Iconsax.edit_2,
              label: 'تعديل',
              onTap: () => Navigator.of(sheet).pop(_TaskAction.edit),
            ),
            _SheetAction(
              icon: Iconsax.trash,
              label: 'حذف',
              onTap: () => Navigator.of(sheet).pop(_TaskAction.delete),
            ),
          ],
        ),
      ),
    ),
  );
  if (!context.mounted || action == null) return;

  switch (action) {
    case _TaskAction.edit:
      await context.push(Routes.taskForm, extra: task);
    case _TaskAction.delete:
      final ok = await AppFeedback.confirm(context,
          title: 'حذف المهمة', message: 'هل تريد حذف "${task.title}"؟', confirmLabel: 'حذف', destructive: true);
      if (!ok) return;
      // The card leaving the list is the feedback; only failures get a message.
      final error = await cubit.delete(task);
      if (error != null) AppFeedback.error(error);
  }
}

enum _TaskAction { edit, delete }

/// A plain row in the sheet: an icon and a word.
class _SheetAction extends StatelessWidget {
  const _SheetAction({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14.r),
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 14.h),
        child: Row(
          children: [
            Icon(icon, size: 22.r),
            SizedBox(width: 14.w),
            Text(label, style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}
