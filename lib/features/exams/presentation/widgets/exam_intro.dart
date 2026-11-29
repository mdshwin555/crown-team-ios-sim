import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../archive/presentation/widgets/archive_folder.dart';
import '../../data/exam_models.dart';

const _ink = Color(0xFF1E1E1E);

/// The exam's first screen, drawn as an admission ticket: the exam on the
/// coloured stub (title and description), its numbers under a perforated
/// tear line, then a few tips.
class ExamIntro extends StatelessWidget {
  const ExamIntro({super.key, required this.exam});

  final ExamDetails exam;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 24.h),
      children: [
        _Ticket(exam: exam),
        SizedBox(height: 24.h),
        Text('قبل أن تبدأ', style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w800)),
        SizedBox(height: 12.h),
        _Tip(icon: Iconsax.tick_circle, color: ArchiveFolderPalette.of(1), text: 'اختر إجابة واحدة لكل سؤال.'),
        _Tip(
            icon: Iconsax.lamp_on, color: ArchiveFolderPalette.of(2), text: 'بعد الإجابة تظهر الإجابة الصحيحة، والشرح عند الخطأ.'),
        _Tip(icon: Iconsax.heart, color: ArchiveFolderPalette.of(5), text: 'اضغط على القلب لحفظ السؤال في المفضلة.'),
      ],
    );
  }
}

/// "ابدأ الاختبار", pinned at the bottom.
class ExamStartBar extends StatelessWidget {
  const ExamStartBar({super.key, required this.retry, required this.onStart});

  /// The student answered this exam before.
  final bool retry;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 12.h),
        child: AppButton(label: retry ? 'ابدأ من جديد' : 'ابدأ الاختبار', icon: Iconsax.play, onPressed: onStart),
      ),
    );
  }
}

class _Ticket extends StatelessWidget {
  const _Ticket({required this.exam});

  final ExamDetails exam;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final notch = 12.r;
    final radius = 24.r;
    final count = exam.questions.length;
    final tried = exam.answeredBefore > 0;
    final description = exam.description?.trim() ?? '';
    final favourites = exam.questions.where((q) => q.isFavorite).length;
    final shadow = [
      BoxShadow(color: AppColors.primary.withValues(alpha: 0.14), blurRadius: 18, offset: const Offset(0, 8))
    ];

    // Two halves, each cut with a quarter circle at the corners where they
    // meet: together a real (see-through) half-circle notch on each side.
    final top = _TicketHalfBorder(radius: radius, notch: notch, notchesAtBottom: true);
    final bottom = _TicketHalfBorder(radius: radius, notch: notch, notchesAtBottom: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The stub: the exam itself.
        DecoratedBox(
          decoration: ShapeDecoration(
            shape: top,
            // No shadow here: it would spill into the notches.
            gradient: const LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [AppColors.primary, AppColors.accent],
            ),
          ),
          child: ClipPath(
            clipper: ShapeBorderClipper(shape: top),
            child: Stack(
              children: [
                PositionedDirectional(
                  end: -20.w,
                  bottom: -26.h,
                  child: Transform.rotate(
                    angle: -0.25,
                    child: Icon(Iconsax.message_question, size: 130.r, color: Colors.white.withValues(alpha: 0.1)),
                  ),
                ),
                // A slightly taller stub, the name and description centred in it.
                ConstrainedBox(
                  // Full width too, so the text centres across the card.
                  constraints: BoxConstraints(minHeight: 130.h, minWidth: double.infinity),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(20.w, 22.h, 20.w, 24.h),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          exam.title.isEmpty ? 'الاختبار' : exam.title,
                          textAlign: TextAlign.center,
                          style:
                              TextStyle(fontSize: 22.sp, height: 1.3, fontWeight: FontWeight.w800, color: Colors.white),
                        ),
                        // The description belongs to the exam: on the ticket, under its name.
                        if (description.isNotEmpty) ...[
                          SizedBox(height: 6.h),
                          Text(
                            description,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13.sp, height: 1.6, color: Colors.white.withValues(alpha: 0.85)),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        // The numbers, under a dashed tear line between the notches.
        DecoratedBox(
          decoration: ShapeDecoration(shape: bottom, shadows: shadow, color: scheme.surface),
          child: Padding(
            padding: EdgeInsets.fromLTRB(12.w, 0, 12.w, 20.h),
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: notch),
                  child: CustomPaint(size: Size(double.infinity, 1.5.h), painter: _DashPainter(AppColors.border)),
                ),
                SizedBox(height: 16.h),
                IntrinsicHeight(
                  child: Row(
                    children: [
                      _Stat(value: '$count', label: 'سؤال'),
                      const _Divider(),
                      _Stat(value: '$count', label: 'العلامة'),
                      const _Divider(),
                      // Tried before: the last result; otherwise how many of its
                      // questions are saved in favourites.
                      tried
                          ? _Stat(value: '${exam.correctBefore}/${exam.answeredBefore}', label: 'آخر نتيجة')
                          : _Stat(value: '$favourites', label: 'في المفضلة'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// One half of the ticket: rounded on its outer edge, with a concave quarter
/// circle cut into the two corners where it meets the other half. Symmetric,
/// so it needs no RTL mirroring.
class _TicketHalfBorder extends ShapeBorder {
  const _TicketHalfBorder({required this.radius, required this.notch, required this.notchesAtBottom});

  final double radius;
  final double notch;
  final bool notchesAtBottom;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => getOuterPath(rect, textDirection: textDirection);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final l = rect.left, t = rect.top, r = rect.right, b = rect.bottom;
    final round = Radius.circular(radius);
    final cut = Radius.circular(notch);

    // Clockwise; rounded corners turn clockwise, the cuts turn back.
    if (notchesAtBottom) {
      return Path()
        ..moveTo(l, t + radius)
        ..arcToPoint(Offset(l + radius, t), radius: round)
        ..lineTo(r - radius, t)
        ..arcToPoint(Offset(r, t + radius), radius: round)
        ..lineTo(r, b - notch)
        ..arcToPoint(Offset(r - notch, b), radius: cut, clockwise: false)
        ..lineTo(l + notch, b)
        ..arcToPoint(Offset(l, b - notch), radius: cut, clockwise: false)
        ..close();
    }
    return Path()
      ..moveTo(l + notch, t)
      ..lineTo(r - notch, t)
      ..arcToPoint(Offset(r, t + notch), radius: cut, clockwise: false)
      ..lineTo(r, b - radius)
      ..arcToPoint(Offset(r - radius, b), radius: round)
      ..lineTo(l + radius, b)
      ..arcToPoint(Offset(l, b - radius), radius: round)
      ..lineTo(l, t + notch)
      ..arcToPoint(Offset(l + notch, t), radius: cut, clockwise: false)
      ..close();
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) =>
      _TicketHalfBorder(radius: radius * t, notch: notch * t, notchesAtBottom: notchesAtBottom);
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          // Scales down rather than overflowing with a large system font.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              // Keeps "3/5" reading left to right.
              textDirection: TextDirection.ltr,
              style: TextStyle(fontSize: 22.sp, height: 1.2, fontWeight: FontWeight.w900, color: AppColors.primary),
            ),
          ),
          SizedBox(height: 2.h),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label,
                style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
          ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) =>
      VerticalDivider(width: 1, thickness: 1, indent: 4.h, endIndent: 4.h, color: AppColors.border);
}

class _DashPainter extends CustomPainter {
  const _DashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = size.height
      ..strokeCap = StrokeCap.round;
    const dash = 6.0, gap = 5.0;
    for (var x = 0.0; x < size.width; x += dash + gap) {
      canvas.drawLine(Offset(x, size.height / 2), Offset((x + dash).clamp(0, size.width), size.height / 2), paint);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}

class _Tip extends StatelessWidget {
  const _Tip({required this.icon, required this.color, required this.text});

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: Row(
        children: [
          Container(
            width: 36.r,
            height: 36.r,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12.r)),
            child: Icon(icon, size: 18.r, color: _ink.withValues(alpha: 0.8)),
          ),
          SizedBox(width: 12.w),
          Expanded(child: Text(text, style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }
}
