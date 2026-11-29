import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:med_team2/core/di/injection.dart';
import 'package:med_team2/core/theme/app_theme.dart';
import 'package:med_team2/core/widgets/confetti.dart';
import 'package:med_team2/features/exams/data/exam_models.dart';
import 'package:med_team2/features/exams/data/exams_repository.dart';
import 'package:med_team2/features/exams/presentation/screens/quiz_screen.dart';
import 'package:mocktail/mocktail.dart';

class _Repo extends Mock implements ExamsRepository {}

Question _q(int id) => Question(id: id, content: 'السؤال رقم $id', choices: [
      Choice(id: id * 10 + 1, content: 'الإجابة الصحيحة $id', isCorrect: true),
      Choice(id: id * 10 + 2, content: 'إجابة خاطئة $id', isCorrect: false),
    ]);

Future<void> _loadCairo() async {
  final loader = FontLoader('Cairo');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    loader.addFont(rootBundle.load('assets/fonts/Cairo-$w.ttf'));
  }
  await loader.load();
}

void main() {
  setUpAll(() async {
    registerFallbackValue(0);
    await _loadCairo();
  });

  setUp(() {
    final repo = _Repo();
    when(() => repo.fetchExam(1)).thenAnswer(
        (_) async => ExamDetails(id: 1, title: 'اختبار', subjectTitle: 'مادة', questions: [_q(1), _q(2), _q(3)]));
    when(() => repo.submitAnswer(any(), any())).thenAnswer((_) async => const AnswerResult(isCorrect: true));
    sl.registerSingleton<ExamsRepository>(repo);
  });
  tearDown(sl.reset);

  for (final (width, height, textScale) in [
    (390.0, 844.0, 1.0),
    (360.0, 740.0, 1.0),
    (360.0, 740.0, 1.3),
  ]) {
    testWidgets('exam flow to the result at ${width}x$height, text x$textScale', (tester) async {
      tester.view.physicalSize = Size(width * 2, height * 2);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      // Haptics calls (in tests the fallback path: system haptics).
      final buzzes = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'HapticFeedback.vibrate') buzzes.add('${call.arguments}');
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));

      final key = GlobalKey();
      await tester.pumpWidget(ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          theme: AppTheme.light(),
          home: RepaintBoundary(
            key: key,
            child: const Directionality(
              textDirection: TextDirection.rtl,
              child: QuizScreen(args: QuizArgs(examId: 1, title: 'اختبار', subjectTitle: 'مادة', questionsCount: 3)),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ابدأ الاختبار'));
      await tester.pumpAndSettle();

      // Next waits for an answer: disabled, and no snackbar.
      await tester.tap(find.text('التالي'));
      await tester.pumpAndSettle();
      expect(find.text('السؤال رقم 1'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);

      // Right, wrong, right.
      for (final (id, pick) in [(1, 'الإجابة الصحيحة 1'), (2, 'إجابة خاطئة 2'), (3, 'الإجابة الصحيحة 3')]) {
        expect(find.text('السؤال رقم $id'), findsOneWidget);
        buzzes.clear();
        await tester.tap(find.text(pick));
        await tester.pumpAndSettle();
        // The phone buzzes on a wrong answer only.
        expect(buzzes, id == 2 ? isNotEmpty : isEmpty, reason: 'question $id');
        await tester.tap(find.text(id == 3 ? 'إنهاء الاختبار' : 'التالي'));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull, reason: 'no overflow');

      // The result.
      expect(find.text('2/3'), findsOneWidget);
      expect(find.text('67%'), findsOneWidget);
      expect(find.text('أداء جيد'), findsOneWidget);
      expect(find.text('صحيحة'), findsOneWidget);
      expect(find.text('خاطئة'), findsOneWidget);
      expect(
          find.byType(CustomPaint).evaluate().where((e) =>
              (e.widget as CustomPaint).painter != null && e.findAncestorWidgetOfExactType<ConfettiRain>() != null),
          isEmpty,
          reason: 'no confetti for 67%');

      // Retry and review: pinned at the bottom, the same width.
      final retry =
          tester.getRect(find.ancestor(of: find.text('إعادة الاختبار'), matching: find.byType(OutlinedButton)));
      final review =
          tester.getRect(find.ancestor(of: find.text('مراجعة الإجابات'), matching: find.byType(FilledButton)));
      expect(retry.width, moreOrLessEquals(review.width, epsilon: 0.5));
      expect(review.bottom, greaterThan(height - 80));

      // Review: one question per page, never two at once.
      await tester.tap(find.text('مراجعة الإجابات'));
      await tester.pumpAndSettle();
      expect(find.text('السؤال رقم 1'), findsOneWidget);
      expect(find.text('السؤال رقم 2'), findsNothing);
      await tester.tap(find.text('التالي'));
      await tester.pumpAndSettle();
      expect(find.text('السؤال رقم 2'), findsOneWidget);
      expect(find.text('السؤال رقم 1'), findsNothing);
      await tester.tap(find.text('التالي'));
      await tester.pumpAndSettle();
      expect(find.text('السؤال رقم 3'), findsOneWidget);
      expect(find.text('التالي'), findsNothing);
      expect(find.text('إعادة الاختبار'), findsOneWidget, reason: 'the last page offers a retry');
      expect(tester.takeException(), isNull);

      // Optional snapshot for a visual check: OUT=<path prefix> flutter test test/quiz_flow_test.dart
      final out = Platform.environment['OUT'];
      if (out != null) {
        await tester.runAsync(() async {
          final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 1);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          File('${out}_${width.toInt()}_$textScale.png').writeAsBytesSync(bytes!.buffer.asUint8List());
        });
      }
    });
  }

  testWidgets('a perfect score rains confetti once, then it clears', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    await tester.pumpWidget(ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, _) => MaterialApp(
        theme: AppTheme.light(),
        home: RepaintBoundary(
          key: key,
          child: const Directionality(
            textDirection: TextDirection.rtl,
            child: QuizScreen(args: QuizArgs(examId: 1, title: 'اختبار', subjectTitle: 'مادة', questionsCount: 3)),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ابدأ الاختبار'));
    await tester.pumpAndSettle();
    for (final id in [1, 2, 3]) {
      await tester.tap(find.text('الإجابة الصحيحة $id'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(id == 3 ? 'إنهاء الاختبار' : 'التالي'));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.text('3/3'), findsOneWidget);
    expect(find.descendant(of: find.byType(ConfettiRain), matching: find.byType(CustomPaint)), findsOneWidget,
        reason: 'confetti is falling');
    expect(tester.takeException(), isNull);

    final out = Platform.environment['OUT'];
    if (out != null) {
      await tester.runAsync(() async {
        final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 1);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File('${out}_confetti.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }

    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byType(ConfettiRain), matching: find.byType(CustomPaint)), findsNothing,
        reason: 'gone once it has fallen');
  });
}
