import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../core/di/injection.dart';
import '../../../core/session/session_cubit.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../data/chat_repository.dart';
import 'cubit/chat_cubit.dart';

/// Conversation with the administration (same thread from any subject).
class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ChatCubit(sl(), sl(), userId: sl<SessionCubit>().state.user?.id ?? 0),
      child: BlocConsumer<ChatCubit, ChatState>(
        listenWhen: (a, b) => b.error != null && a.error != b.error,
        listener: (_, state) => AppFeedback.error(state.error!),
        builder: (context, state) {
          final cubit = context.read<ChatCubit>();
          final messages = state.messages;
          return Scaffold(
            appBar: AppBar(title: const Text('تواصل مع الإدارة')),
            body: Column(
              children: [
                Expanded(
                  child: state.loading
                      ? const _ChatSkeleton()
                      : messages.isEmpty
                      ? const MessageView(
                          icon: Iconsax.messages_2,
                          title: 'ابدأ المحادثة',
                          subtitle: 'اكتب سؤالك أو مشكلتك وسترد الإدارة هنا.',
                        )
                      : ListView.builder(
                          controller: cubit.scrollController,
                          padding: EdgeInsets.fromLTRB(18.w, 12.h, 18.w, 12.h),
                          itemCount: messages.length,
                          itemBuilder: (_, i) {
                            final day = messages[i].sentAt;
                            final previous = i == 0 ? null : messages[i - 1].sentAt;
                            final newDay = day != null && (previous == null || !DateUtils.isSameDay(day, previous));
                            return Column(
                              children: [
                                if (newDay) _DayChip(day: day),
                                _Bubble(message: messages[i]),
                              ],
                            );
                          },
                        ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(12.w, 6.h, 12.w, 10.h),
                    child: Row(
                      // The button stays beside the last line as the field grows.
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: TextField(
                            controller: cubit.inputController,
                            minLines: 1,
                            maxLines: 4,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => cubit.send(),
                            decoration: const InputDecoration(hintText: 'اكتب رسالتك…'),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        // A rounded square as tall as a one-line field, same corners as the field.
                        SizedBox.square(
                          dimension: 48.h,
                          child: FilledButton(
                            onPressed: state.sending ? null : cubit.send,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.6),
                              padding: EdgeInsets.zero,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14.r)),
                            ),
                            child: state.sending
                                ? SizedBox.square(
                                    dimension: 18.r,
                                    child: const CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                // Iconsax.send_1 points left-to-right; mirror it so it points the reading direction.
                                : Transform.flip(
                                    flipX: true,
                                    child: Icon(Iconsax.send_1, color: Colors.white, size: 22.r),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Shimmering bubbles, alternating sides, while the conversation loads.
class _ChatSkeleton extends StatelessWidget {
  const _ChatSkeleton();

  static final _placeholders = [
    for (final (i, text) in const [
      'مرحبا، عندي سؤال عن المحاضرة',
      'أهلاً، تفضل',
      'أين أجد ملاحظاتي على المحاضرة؟',
      'افتح المحاضرة لعرض ملاحظاتك',
      'تمام شكراً',
      'العفو',
    ].indexed)
      ChatMessage(id: i, content: text, isMine: i.isEven, timeLabel: '', sentAt: DateTime(2026)),
  ];

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(18.w, 12.h, 18.w, 12.h),
        children: [for (final m in _placeholders) _Bubble(message: m)],
      ),
    );
  }
}

/// "اليوم" / "أمس" / a date, centred above the first message of each day.
class _DayChip extends StatelessWidget {
  const _DayChip({required this.day});

  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    final date = DateUtils.dateOnly(day);
    final label = date == today
        ? 'اليوم'
        : date == today.subtract(const Duration(days: 1))
        ? 'أمس'
        : '${day.day} ${Formatters.monthName(day)} ${day.year}';

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 10.h),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 3.h),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(8.r),
        ),
        child: Text(
          label,
          style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
        ),
      ),
    );
  }
}

/// A chat bubble with a tail at its bottom corner and the send time inside it.
class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final mine = message.isMine;
    final color = mine ? AppColors.primary : Theme.of(context).colorScheme.surface;
    final metaColor = mine ? Colors.white70 : AppColors.muted;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final small = Radius.circular(4.r);
    final big = Radius.circular(16.r);
    final sentAt = message.sentAt;

    return Align(
      // RTL: start (right) for my messages, end (left) for the admin's.
      alignment: mine ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
      child: Padding(
        padding: EdgeInsets.only(bottom: 6.h),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.75),
              padding: EdgeInsetsDirectional.fromSTEB(12.w, 8.h, 12.w, 6.h),
              decoration: BoxDecoration(
                color: color,
                // The corner the tail grows from is nearly square.
                borderRadius: BorderRadiusDirectional.only(
                  topStart: big,
                  topEnd: big,
                  bottomStart: mine ? small : big,
                  bottomEnd: mine ? big : small,
                ),
              ),
              child: Column(
                // Start = right in Arabic: the text and the time both line up there.
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Trimmed: replies typed with trailing Enter presses showed blank lines.
                  Text(
                    message.content.trim(),
                    style: TextStyle(fontSize: 14.sp, color: mine ? Colors.white : null, height: 1.5),
                  ),
                  SizedBox(height: 2.h),
                  // Not sent yet (offline): a clock instead of the time.
                  message.pending
                      ? Icon(Iconsax.clock, size: 12.r, color: metaColor)
                      : Text(
                          sentAt != null ? Formatters.time(sentAt) : message.timeLabel,
                          style: TextStyle(fontSize: 10.sp, color: metaColor),
                        ),
                ],
              ),
            ),
            PositionedDirectional(
              bottom: 0,
              start: mine ? -6.w : null,
              end: mine ? null : -6.w,
              child: CustomPaint(
                size: Size(8.w, 13.h),
                // Mine sits at the start edge: the right in RTL, the left in LTR.
                painter: _TailPainter(color: color, pointsRight: mine == rtl),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TailPainter extends CustomPainter {
  const _TailPainter({required this.color, required this.pointsRight});

  final Color color;
  final bool pointsRight;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // Drawn pointing right (attached on its left edge), then mirrored if needed.
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(0, h)
      ..lineTo(w, h)
      ..cubicTo(w * 0.45, h * 0.88, w * 0.06, h * 0.55, 0, 0)
      ..close();
    if (!pointsRight) {
      canvas
        ..translate(w, 0)
        ..scale(-1, 1);
    }
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_TailPainter oldDelegate) => oldDelegate.color != color || oldDelegate.pointsRight != pointsRight;
}
