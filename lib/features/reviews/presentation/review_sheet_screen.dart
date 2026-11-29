import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';

import '../../../core/di/injection.dart';
import '../../../core/state/resource_cubit.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_feedback.dart';
import '../data/review_sheet.dart';
import 'cubit/reviews_cubit.dart';

/// One review sheet: a teal card counting down to the review (and, once it
/// is due, asking how it went: صعب → a week, متوسط → 15 days, سهل → a month),
/// then the lecture it belongs to and the student's notes.
class ReviewSheetScreen extends StatelessWidget {
  const ReviewSheetScreen({super.key, required this.sheet});

  final ReviewSheet sheet;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ReviewsCubit(sl(), sl(), subjectId: sheet.subjectId),
      child: BlocBuilder<ReviewsCubit, ResourceState<List<ReviewSheet>>>(
        builder: (context, state) {
          final cubit = context.read<ReviewsCubit>();
          final current = state.data?.firstWhere((s) => s.id == sheet.id, orElse: () => sheet) ?? sheet;
          final notes = current.description?.trim() ?? '';

          return Scaffold(
            appBar: AppBar(
              // The sheet's own title, whole (two lines if needed).
              title: Text(current.title, maxLines: 2, style: TextStyle(fontSize: 16.sp, height: 1.3, fontWeight: FontWeight.w800)),
              actions: [
                IconButton(
                  tooltip: 'حذف',
                  icon: const Icon(Iconsax.trash, color: AppColors.danger),
                  onPressed: () async {
                    final ok = await AppFeedback.confirm(context,
                        title: 'حذف ورقة المراجعة', message: 'هل تريد حذف "${current.title}"؟', confirmLabel: 'حذف', destructive: true);
                    if (!ok) return;
                    final error = await cubit.delete(current);
                    if (error != null) return AppFeedback.error(error);
                    if (context.mounted) context.pop();
                  },
                ),
              ],
            ),
            // When the sheet was created, pinned at the very bottom.
            bottomNavigationBar: current.createdAt == null
                ? null
                : SafeArea(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 10.h),
                      child: Text(
                        'أُنشئت في ${Formatters.date(current.createdAt!)}',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11.sp, color: AppColors.muted),
                      ),
                    ),
                  ),
            body: ListView(
              padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 24.h),
              children: [
                _CountdownCard(
                  reviewAt: current.reviewAt,
                  due: current.isDue,
                  onRate: (ease) async {
                    final error = await cubit.evaluate(current, ease);
                    if (error != null) return AppFeedback.error(error);
                    AppFeedback.success('سيصلك تذكير ${ease.hint} لمراجعة "${current.title}"');
                  },
                ),
                if (current.lectureTitle != null) ...[
                  SizedBox(height: 14.h),
                  _WhiteCard(
                    child: Row(
                      children: [
                        const _IconBox(icon: Iconsax.book_1),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if ((current.subjectTitle ?? '').isNotEmpty)
                                Text(current.subjectTitle!,
                                    style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w700, color: AppColors.primary)),
                              Text(current.lectureTitle!, style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w800)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (notes.isNotEmpty) ...[
                  SizedBox(height: 14.h),
                  _WhiteCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Iconsax.note_text, size: 16.r, color: AppColors.primary),
                            SizedBox(width: 6.w),
                            Text('ملاحظاتك', style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w800, color: AppColors.primary)),
                          ],
                        ),
                        SizedBox(height: 8.h),
                        Text(notes, style: TextStyle(fontSize: 14.sp, height: 1.75)),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

/// The teal card on top. Before the review: "بعد 5 أيام" / "غداً" over the
/// full date. When it is due: "حان وقت المراجعة", "كيف كانت؟" and the three
/// choices (صعب / متوسط / سهل) right inside it.
class _CountdownCard extends StatelessWidget {
  const _CountdownCard({required this.reviewAt, required this.due, required this.onRate});

  final DateTime reviewAt;
  final bool due;
  final ValueChanged<ReviewEase> onRate;

  String _headline() {
    if (due) return 'حان وقت المراجعة';
    final now = DateTime.now();
    final days = DateTime(reviewAt.year, reviewAt.month, reviewAt.day).difference(DateTime(now.year, now.month, now.day)).inDays;
    return switch (days) {
      1 => 'المراجعة غداً',
      2 => 'المراجعة بعد يومين',
      <= 10 => 'المراجعة بعد $days أيام',
      _ => 'المراجعة بعد $days يوماً',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(22.r),
        boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.25), blurRadius: 14, offset: const Offset(0, 6))],
      ),
      child: Stack(
        children: [
          PositionedDirectional(
            end: -14.w,
            bottom: -22.h,
            child: Transform.rotate(
              angle: -0.2,
              child: Icon(Iconsax.calendar_tick, size: 110.r, color: Colors.white.withValues(alpha: 0.09)),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(18.r),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(due ? Iconsax.timer_1 : Iconsax.calendar_1, size: 16.r, color: Colors.white70),
                    SizedBox(width: 6.w),
                    Text('موعد المراجعة', style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w700, color: Colors.white70)),
                  ],
                ),
                SizedBox(height: 8.h),
                Text(_headline(), style: TextStyle(fontSize: 22.sp, fontWeight: FontWeight.w800, color: Colors.white)),
                SizedBox(height: 4.h),
                Text(due ? 'كيف كانت المراجعة؟' : Formatters.longDate(reviewAt),
                    style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w600, color: Colors.white.withValues(alpha: 0.75))),
                if (due) ...[
                  SizedBox(height: 14.h),
                  Row(
                    children: [
                      for (final ease in ReviewEase.values) ...[
                        Expanded(child: _EaseCard(ease: ease, onTap: () => onRate(ease))),
                        if (ease != ReviewEase.values.last) SizedBox(width: 8.w),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WhiteCard extends StatelessWidget {
  const _WhiteCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(14.r),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(18.r),
      ),
      child: child,
    );
  }
}

class _IconBox extends StatelessWidget {
  const _IconBox({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40.r,
      height: 40.r,
      decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12.r)),
      child: Icon(icon, size: 20.r, color: AppColors.primary),
    );
  }
}

/// صعب / متوسط / سهل on the teal card: a face, the word and when the next
/// review would be, on white glass that gets stronger from hard to easy.
class _EaseCard extends StatelessWidget {
  const _EaseCard({required this.ease, required this.onTap});

  final ReviewEase ease;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (icon, alpha) = switch (ease) {
      ReviewEase.hard => (Iconsax.emoji_sad, 0.12),
      ReviewEase.medium => (Iconsax.emoji_normal, 0.18),
      ReviewEase.easy => (Iconsax.emoji_happy, 0.26),
    };
    final radius = BorderRadius.circular(16.r);

    return Material(
      color: Colors.white.withValues(alpha: alpha),
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 14.h),
          child: Column(
            children: [
              Icon(icon, size: 26.r, color: Colors.white),
              SizedBox(height: 6.h),
              Text(ease.label, style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w800, color: Colors.white)),
              SizedBox(height: 2.h),
              Text(ease.hint, style: TextStyle(fontSize: 10.sp, color: Colors.white.withValues(alpha: 0.75))),
            ],
          ),
        ),
      ),
    );
  }
}
