import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:med_team2/core/theme/app_theme.dart';
import 'package:med_team2/features/exams/data/exam_models.dart';
import 'package:med_team2/features/exams/presentation/widgets/exam_intro.dart';

/// The real Cairo font, so text widths match the phone.
Future<void> _loadCairo() async {
  final loader = FontLoader('Cairo');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    loader.addFont(rootBundle.load('assets/fonts/Cairo-$w.ttf'));
  }
  await loader.load();
}

const _question = Question(id: 1, content: 'س', choices: [Choice(id: 1, content: 'أ', isCorrect: true)]);

ExamDetails _exam({int answered = 0, int correct = 0}) => ExamDetails(
      id: 1,
      title: 'الامتحان النهائي التجريبي لمقرر مداواة الأسنان الترميمية',
      subjectTitle: 'مداواة الأسنان الترميمية 1',
      questions: [...List.filled(3, _question), ...List.filled(2, _question.copyWith(isFavorite: true))],
      description: 'أسئلة شاملة على المقرر.',
      answeredBefore: answered,
      correctBefore: correct,
    );

void main() {
  setUpAll(_loadCairo);

  test('reads the description and the earlier attempt', () {
    final exam = ExamDetails.fromJson({
      'id': 3,
      'title': 'ت',
      'description': 'وصف',
      'type': 'review',
      'subject': {'id': 2, 'title': 'م'},
      'questions': [],
      'statistics': {'answered_questions': 4, 'correct_answers': 3},
    });
    expect(exam.description, 'وصف');
    expect(exam.answeredBefore, 4);
    expect(exam.correctBefore, 3);
  });

  for (final (width, height, textScale) in [
    (390.0, 844.0, 1.0),
    (360.0, 740.0, 1.0),
    (360.0, 740.0, 1.3),
  ]) {
    for (final tried in [false, true]) {
      testWidgets('exam intro at ${width}x$height, text x$textScale, ${tried ? 'tried before' : 'first try'}',
          (tester) async {
        tester.view.physicalSize = Size(width * 3, height * 3);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        tester.platformDispatcher.textScaleFactorTestValue = textScale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        final exam = tried ? _exam(answered: 5, correct: 3) : _exam();
        var started = false;
        await tester.pumpWidget(ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (_, _) => MaterialApp(
            theme: AppTheme.light(),
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: ExamIntro(exam: exam),
                bottomNavigationBar: ExamStartBar(retry: exam.answeredBefore > 0, onStart: () => started = true),
              ),
            ),
          ),
        ));
        expect(tester.takeException(), isNull, reason: 'no overflow');

        // The long title is shown whole, on the ticket.
        expect(find.text(exam.title), findsOneWidget);
        expect(find.text('امتحان'), findsNothing, reason: 'no type label');
        expect(find.text('مداواة الأسنان الترميمية 1'), findsNothing, reason: 'title and description only');
        // The description sits on the ticket, under the title.
        final title = tester.getRect(find.text(exam.title));
        expect(tester.getRect(find.text('أسئلة شاملة على المقرر.')).top, greaterThanOrEqualTo(title.bottom));
        expect(find.text('5'), findsNWidgets(2)); // questions and full mark

        if (tried) {
          expect(find.text('3/5'), findsOneWidget);
          expect(find.text('آخر نتيجة'), findsOneWidget);
        } else {
          expect(find.text('آخر نتيجة'), findsNothing);
          expect(find.text('في المفضلة'), findsOneWidget);
          expect(find.text('2'), findsOneWidget, reason: 'two favourite questions');
        }

        // Start is pinned at the bottom and works.
        final label = tried ? 'ابدأ من جديد' : 'ابدأ الاختبار';
        expect(tester.getRect(find.text(label)).bottom, greaterThan(height - 80));
        await tester.tap(find.text(label));
        expect(started, isTrue);
      });
    }
  }
}
