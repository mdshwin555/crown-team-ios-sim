import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/device/haptics.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/widgets/confetti.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../archive/presentation/widgets/archive_folder.dart';
import '../../../favorites/presentation/cubit/favorites_cubit.dart';
import '../cubit/quiz_cubit.dart';
import '../widgets/exam_intro.dart';
import '../widgets/question_view.dart';

class QuizArgs {
  const QuizArgs({required this.examId, required this.title, required this.subjectTitle, required this.questionsCount});

  final int examId;
  final String title;
  final String subjectTitle;
  final int questionsCount;
}

/// The whole exam flow on one route: intro → questions → result → review.
class QuizScreen extends StatelessWidget {
  const QuizScreen({super.key, required this.args});

  final QuizArgs args;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => QuizCubit(sl(), args.examId),
      child: BlocConsumer<QuizCubit, QuizState>(
        listenWhen: (a, b) => b.notice != null && a.notice != b.notice,
        listener: (context, state) => AppFeedback.info(state.notice!),
        builder: (context, state) {
          final cubit = context.read<QuizCubit>();
          // Favourites may have changed during the attempt; refresh the tab once on leaving.
          return PopScope(
            onPopInvokedWithResult: (didPop, _) {
              if (didPop) sl<FavoritesCubit>().refreshIfSignedIn();
            },
            child: Scaffold(
              appBar: AppBar(
                title: Text(args.title.isEmpty ? 'الاختبار' : args.title),
              ),
              body: SafeArea(
                child: switch (state.phase) {
                  QuizPhase.loading => const LoadingView(),
                  QuizPhase.failure => MessageView.error(message: state.error!, onRetry: cubit.load),
                  QuizPhase.intro => ExamIntro(exam: state.exam!),
                  QuizPhase.answering => _Answering(state: state),
                  QuizPhase.result => _Result(state: state),
                  QuizPhase.review => _Review(state: state),
                },
              ),
              // In the bottom bar (not the body) so snackbars float above the buttons.
              bottomNavigationBar: switch (state.phase) {
                QuizPhase.intro => ExamStartBar(retry: state.exam!.answeredBefore > 0, onStart: cubit.start),
                QuizPhase.answering => _AnswerControls(state: state),
                QuizPhase.result => const _ResultActions(),
                _ => null,
              },
            ),
          );
        },
      ),
    );
  }
}

class _Answering extends StatelessWidget {
  const _Answering({required this.state});

  final QuizState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<QuizCubit>();
    final question = state.current!;

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 20.h),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: QuestionView(
                key: ValueKey(question.id),
                question: question,
                index: state.index,
                total: state.questions.length,
                onChoose: (i) {
                  // The phone buzzes and the card shakes on a wrong answer.
                  if (!question.choices[i].isCorrect) Haptics.wrongAnswer();
                  cubit.choose(i);
                },
                action: _FavoriteButton(isFavorite: question.isFavorite, onTap: cubit.toggleFavorite),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FavoriteButton extends StatelessWidget {
  const _FavoriteButton({required this.isFavorite, required this.onTap});

  final bool isFavorite;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: isFavorite ? 'إزالة من المفضلة' : 'إضافة إلى المفضلة',
      child: Material(
        // On the primary question card.
        color: Colors.white.withValues(alpha: isFavorite ? 0.95 : 0.18),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox.square(
            dimension: 38.r,
            child: Icon(
              isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              size: 20.r,
              color: isFavorite ? AppColors.danger : Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

/// Previous / next (or finish) for the current question, the same size.
/// Next stays disabled until the question is answered (no snackbar).
class _AnswerControls extends StatelessWidget {
  const _AnswerControls({required this.state});

  final QuizState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<QuizCubit>();
    final answered = state.current?.isAnswered ?? false;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 12.h),
        child: Row(
          children: [
            if (!state.isFirst) ...[
              Expanded(child: AppOutlinedButton(label: 'السابق', onPressed: cubit.previous)),
              SizedBox(width: 12.w),
            ],
            Expanded(
              child: AppButton(
                label: state.isLast ? 'إنهاء الاختبار' : 'التالي',
                onPressed: answered ? cubit.next : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The score: a ring in the app colour with "4/6" inside, one line about it,
/// and the right / wrong counts; confetti for a good score. The actions sit
/// in the bottom bar.
class _Result extends StatelessWidget {
  const _Result({required this.state});

  final QuizState state;

  @override
  Widget build(BuildContext context) {
    final total = state.questions.length;
    final correct = state.correctCount;
    final percent = state.scorePercent.round();

    final body = Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 24.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: 180.r,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: state.scorePercent / 100),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeOutCubic,
                    builder: (_, value, _) => CircularProgressIndicator(
                      value: value,
                      strokeWidth: 10.r,
                      strokeCap: StrokeCap.round,
                      color: AppColors.primary,
                      backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                    ),
                  ),
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Numbers read left to right: "4/6".
                        Text(
                          '$correct/$total',
                          textDirection: TextDirection.ltr,
                          style: TextStyle(fontSize: 38.sp, height: 1.1, fontWeight: FontWeight.w900),
                        ),
                        Text(
                          '$percent%',
                          textDirection: TextDirection.ltr,
                          style:
                              TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 24.h),
            Text(
              percent >= 80 ? 'أداء ممتاز' : (percent >= 50 ? 'أداء جيد' : 'تحتاج إلى مراجعة'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20.sp, fontWeight: FontWeight.w800),
            ),
            SizedBox(height: 24.h),
            Row(
              children: [
                _Count(value: correct, label: 'صحيحة', color: AppColors.success),
                SizedBox(width: 12.w),
                _Count(value: state.answeredCount - correct, label: 'خاطئة', color: AppColors.danger),
              ],
            ),
          ],
        ),
      ),
    );

    return Stack(
      children: [
        Positioned.fill(child: body),
        // A good score: paper confetti rains once from the top.
        if (percent >= _confettiFrom)
          Positioned.fill(child: ConfettiRain(colors: [...ArchiveFolderPalette.colors, AppColors.primary])),
      ],
    );
  }
}

/// The score (percent) from which the result celebrates with confetti.
const _confettiFrom = 80;

class _Count extends StatelessWidget {
  const _Count({required this.value, required this.label, required this.color});

  final int value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 14.h),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(18.r),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(width: 10.r, height: 10.r, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            SizedBox(width: 8.w),
            Text('$value', style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.w900)),
            SizedBox(width: 6.w),
            Text(label, style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}

/// Retry and review, the same size, at the bottom of the result.
class _ResultActions extends StatelessWidget {
  const _ResultActions();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<QuizCubit>();
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 12.h),
        child: Row(
          children: [
            Expanded(child: AppOutlinedButton(label: 'إعادة الاختبار', onPressed: cubit.restart)),
            SizedBox(width: 12.w),
            Expanded(child: AppButton(label: 'مراجعة الإجابات', onPressed: cubit.showReview)),
          ],
        ),
      ),
    );
  }
}

/// The answers, one question per page (as while answering), so each one has
/// a clear start and end. Swipe or use the buttons; the last page offers a
/// retry.
class _Review extends StatefulWidget {
  const _Review({required this.state});

  final QuizState state;

  @override
  State<_Review> createState() => _ReviewState();
}

class _ReviewState extends State<_Review> {
  final _pages = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int page) =>
      _pages.animateToPage(page, duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic);

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<QuizCubit>();
    final questions = widget.state.questions;
    final last = _page == questions.length - 1;

    return Column(
      children: [
        Expanded(
          child: PageView.builder(
            controller: _pages,
            itemCount: questions.length,
            onPageChanged: (page) => setState(() => _page = page),
            itemBuilder: (context, i) => SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 20.h),
              child: QuestionView(question: questions[i], index: i, total: questions.length),
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 12.h),
            child: Row(
              children: [
                Expanded(
                  child: AppOutlinedButton(label: 'السابق', onPressed: _page == 0 ? null : () => _go(_page - 1)),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: last
                      ? AppButton(label: 'إعادة الاختبار', onPressed: cubit.restart)
                      : AppButton(label: 'التالي', onPressed: () => _go(_page + 1)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
