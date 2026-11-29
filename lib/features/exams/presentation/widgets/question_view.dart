import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../archive/presentation/widgets/archive_folder.dart';
import '../../data/exam_models.dart';

const _ink = Color(0xFF1E1E1E);

/// The question card is the app colour; the cards behind are paler shades.
const _card = AppColors.primary;

/// Arabic letters for the choices, in order.
const _letters = ['أ', 'ب', 'ج', 'د', 'هـ', 'و', 'ز', 'ح'];

/// A question as the top card of a deck (the cards behind it are the
/// questions still to come), its choices as simple cards, and after a wrong
/// answer the explanation on a sticky note. Used by the quiz, the review
/// and the favourites.
class QuestionView extends StatelessWidget {
  const QuestionView({
    super.key,
    required this.question,
    this.onChoose,
    this.index,
    this.total,
    this.action,
    this.showExplanation = true,
  });

  final Question question;

  /// Null makes the choices read-only.
  final ValueChanged<int>? onChoose;

  /// Position in the exam (0-based) and its size: the big "01/06" and the
  /// deck behind. Both null for a lone question (favourites).
  final int? index;
  final int? total;

  /// A button on the card's top end (the quiz's favourite heart).
  final Widget? action;

  /// Off where the page shows the explanation itself (the favourites' lamp),
  /// so it never appears twice.
  final bool showExplanation;

  @override
  Widget build(BuildContext context) {
    final answered = question.isAnswered;
    final explanation = question.explanation?.trim() ?? '';
    final behind = index != null && total != null ? math.min(2, total! - index! - 1) : 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Deck(
          color: _card,
          behind: [for (var k = 1; k <= behind; k++) Color.lerp(_card, Colors.white, 0.35 + 0.25 * k)!],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (index != null)
                    // Numbers read left to right: "01/06".
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: (index! + 1).toString().padLeft(2, '0'),
                              style: TextStyle(
                                  fontSize: 30.sp, height: 1, fontWeight: FontWeight.w900, color: Colors.white),
                            ),
                            if (total != null)
                              TextSpan(
                                text: '/${total.toString().padLeft(2, '0')}',
                                style: TextStyle(
                                    fontSize: 14.sp,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white.withValues(alpha: 0.55)),
                              ),
                          ],
                        ),
                      ),
                    ),
                  const Spacer(),
                  ?action,
                ],
              ),
              SizedBox(height: 14.h),
              Text(
                question.content,
                style: TextStyle(fontSize: 18.sp, height: 1.6, fontWeight: FontWeight.w800, color: Colors.white),
              ),
            ],
          ),
        ),
        SizedBox(height: 18.h),
        for (var c = 0; c < question.choices.length; c++)
          _ChoiceCard(
            letter: c < _letters.length ? _letters[c] : '${c + 1}',
            text: question.choices[c].content,
            selected: question.selectedChoiceId == question.choices[c].id,
            reveal: answered,
            isCorrect: question.choices[c].isCorrect,
            // Answered: locked, so the correct choice can't be picked after seeing it.
            onTap: onChoose == null || answered ? null : () => onChoose!(c),
          ),
        // The explanation only for a wrong answer; a right one needs none.
        if (showExplanation && answered && !question.isAnsweredCorrectly && explanation.isNotEmpty) ...[
          SizedBox(height: 14.h),
          ExplanationNote(text: explanation),
        ],
      ],
    );
  }
}

/// The question card with up to two cards peeking out below it.
class _Deck extends StatelessWidget {
  const _Deck({required this.color, required this.behind, required this.child});

  final Color color;
  final List<Color> behind;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final peek = 9.h;
    final radius = BorderRadius.circular(26.r);
    return Padding(
      padding: EdgeInsets.only(bottom: peek * behind.length),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Furthest first, so the nearer card paints over it.
          for (var k = behind.length; k >= 1; k--)
            Positioned(
              left: 14.w * k,
              right: 14.w * k,
              top: 0,
              bottom: -peek * k,
              child: DecoratedBox(
                decoration: BoxDecoration(color: behind[k - 1], borderRadius: radius),
              ),
            ),
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(20.w, 18.h, 20.w, 24.h),
            decoration: BoxDecoration(
              color: color,
              borderRadius: radius,
              boxShadow: [BoxShadow(color: _card.withValues(alpha: 0.25), blurRadius: 14, offset: const Offset(0, 6))],
            ),
            child: child,
          ),
        ],
      ),
    );
  }
}

/// A choice on a simple white card with its letter. Once answered only the
/// border tells: green on the right card, red on the wrong pick; the rest fade.
class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.letter,
    required this.text,
    required this.selected,
    required this.reveal,
    required this.isCorrect,
    this.onTap,
  });

  final String letter;
  final String text;
  final bool selected;
  final bool reveal;
  final bool isCorrect;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final right = reveal && isCorrect;
    final wrong = reveal && selected && !isCorrect;
    final accent = right ? AppColors.success : (wrong ? AppColors.danger : null);
    final faded = reveal && accent == null;
    final radius = BorderRadius.circular(16.r);

    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: _ShakeOnWrong(
        wrong: wrong,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: faded ? 0.5 : 1,
          child: Material(
            color: scheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: radius,
              side: BorderSide(color: accent ?? Colors.transparent, width: 2),
            ),
            child: InkWell(
              borderRadius: radius,
              onTap: onTap,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
                child: Row(
                  children: [
                    Container(
                      width: 30.r,
                      height: 30.r,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(9.r)),
                      child: Text(letter,
                          style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w800, color: AppColors.primary)),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Text(
                        text,
                        style: TextStyle(
                          fontSize: 14.5.sp,
                          height: 1.5,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shakes its child sideways once, when [wrong] turns true (the moment of a
/// wrong answer), never on first build: reopening a question stays still.
class _ShakeOnWrong extends StatefulWidget {
  const _ShakeOnWrong({required this.wrong, required this.child});

  final bool wrong;
  final Widget child;

  @override
  State<_ShakeOnWrong> createState() => _ShakeOnWrongState();
}

class _ShakeOnWrongState extends State<_ShakeOnWrong> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 450));

  @override
  void didUpdateWidget(_ShakeOnWrong old) {
    super.didUpdateWidget(old);
    if (widget.wrong && !old.wrong) _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = _controller.value;
        // Three swings, fading out.
        final dx = math.sin(t * math.pi * 6) * 10.w * (1 - t);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
    );
  }
}

/// The explanation on a slightly tilted sticky note with a strip of tape.
/// Also the favourites' hint.
class ExplanationNote extends StatelessWidget {
  const ExplanationNote({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -0.015,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Container(
            width: double.infinity,
            margin: EdgeInsets.only(top: 8.h),
            padding: EdgeInsets.fromLTRB(16.w, 18.h, 16.w, 16.h),
            decoration: BoxDecoration(
              color: ArchiveFolderPalette.of(2),
              borderRadius: BorderRadius.circular(6.r),
              boxShadow: [BoxShadow(color: _ink.withValues(alpha: 0.08), blurRadius: 10, offset: const Offset(0, 5))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Iconsax.lamp_on, size: 18.r, color: _ink),
                    SizedBox(width: 6.w),
                    Text('الشرح', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w900, color: _ink)),
                  ],
                ),
                SizedBox(height: 6.h),
                Text(text, style: TextStyle(fontSize: 14.sp, height: 1.6, color: _ink.withValues(alpha: 0.85))),
              ],
            ),
          ),
          // The tape.
          Transform.rotate(
            angle: 0.05,
            child: Container(
              width: 70.w,
              height: 18.h,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
