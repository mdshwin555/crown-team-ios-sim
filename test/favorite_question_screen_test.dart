import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:med_team2/core/theme/app_theme.dart';
import 'package:med_team2/features/exams/data/exam_models.dart';
import 'package:med_team2/features/favorites/presentation/screens/favorite_question_screen.dart';

/// Saved after a wrong answer, so the quiz would show its explanation.
const _question = Question(
  id: 1,
  content: 'سؤال',
  explanation: 'الشرح هنا',
  selectedChoiceId: 2,
  isFavorite: true,
  examTitle: 'تصنيف النخور والتحضيرات',
  subjectTitle: 'مداواة الأسنان الترميمية 1',
  choices: [
    Choice(id: 1, content: 'صحيح', isCorrect: true),
    Choice(id: 2, content: 'خاطئ', isCorrect: false),
  ],
);

void main() {
  testWidgets('the hint shows once, only from the lamp, and the exam names the page', (tester) async {
    await tester.pumpWidget(ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, _) => MaterialApp(
        theme: AppTheme.light(),
        home: const Directionality(
          textDirection: TextDirection.rtl,
          child: FavoriteQuestionScreen(question: _question),
        ),
      ),
    ));

    expect(find.text('تصنيف النخور والتحضيرات'), findsOneWidget, reason: 'exam title in the top bar');
    expect(find.text('مداواة الأسنان الترميمية 1'), findsNothing, reason: 'no subject line');
    expect(find.text('الشرح هنا'), findsNothing, reason: 'hidden until the lamp');

    await tester.tap(find.byTooltip('تلميح'));
    await tester.pumpAndSettle();
    expect(find.text('الشرح هنا'), findsOneWidget, reason: 'exactly one hint');

    await tester.tap(find.byTooltip('إخفاء التلميح'));
    await tester.pumpAndSettle();
    expect(find.text('الشرح هنا'), findsNothing);
  });
}
