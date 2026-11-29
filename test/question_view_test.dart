import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:med_team2/core/theme/app_theme.dart';
import 'package:med_team2/features/exams/data/exam_models.dart';
import 'package:med_team2/features/exams/presentation/widgets/question_view.dart';

const _question = Question(
  id: 1,
  content: 'سؤال',
  explanation: 'الشرح هنا',
  choices: [
    Choice(id: 1, content: 'صحيح', isCorrect: true),
    Choice(id: 2, content: 'خاطئ', isCorrect: false),
  ],
);

Widget _app(Question q) => ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, _) => MaterialApp(
        theme: AppTheme.light(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: SingleChildScrollView(child: QuestionView(question: q, index: 0, total: 3, onChoose: (_) {})),
          ),
        ),
      ),
    );

/// How far the card holding [text] is pushed sideways right now.
double _shift(WidgetTester tester, String text) {
  final transforms = tester.widgetList<Transform>(find.ancestor(of: find.text(text), matching: find.byType(Transform)));
  return transforms.fold(0.0, (sum, t) => sum + t.transform.getTranslation().x.abs());
}

void main() {
  testWidgets('a wrong answer shakes its card and shows the explanation', (tester) async {
    await tester.pumpWidget(_app(_question));
    expect(find.text('الشرح هنا'), findsNothing);
    expect(find.text('أ'), findsOneWidget);

    await tester.pumpWidget(_app(_question.copyWith(selectedChoiceId: 2)));
    await tester.pump(const Duration(milliseconds: 60));
    expect(_shift(tester, 'خاطئ'), greaterThan(1), reason: 'shakes when answered wrong');
    expect(_shift(tester, 'صحيح'), 0, reason: 'only the wrong card shakes');
    await tester.pumpAndSettle();
    expect(_shift(tester, 'خاطئ'), lessThan(0.01), reason: 'settles back');

    expect(find.text('الشرح هنا'), findsOneWidget, reason: 'explanation after a wrong answer');
    // Letters stay; no tick or cross: only the border tells.
    expect(find.text('أ'), findsOneWidget);
    expect(find.text('ب'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsNothing);
    expect(find.byIcon(Icons.close_rounded), findsNothing);
  });

  testWidgets('a right answer shows no explanation', (tester) async {
    await tester.pumpWidget(_app(_question.copyWith(selectedChoiceId: 1)));
    expect(find.text('الشرح هنا'), findsNothing);
  });

  testWidgets('reopening an answered wrong question does not shake', (tester) async {
    await tester.pumpWidget(_app(_question.copyWith(selectedChoiceId: 2)));
    await tester.pump(const Duration(milliseconds: 60));
    expect(_shift(tester, 'خاطئ'), lessThan(0.01));
  });
}
