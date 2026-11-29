import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:med_team2/core/di/injection.dart';
import 'package:med_team2/core/notifications/reminder_service.dart';
import 'package:med_team2/core/session/app_user.dart';
import 'package:med_team2/core/session/session_cubit.dart';
import 'package:med_team2/core/session/session_state.dart';
import 'package:med_team2/core/theme/app_theme.dart';
import 'package:med_team2/core/widgets/accent_tile.dart';
import 'package:med_team2/features/reviews/data/reviews_repository.dart';
import 'package:med_team2/features/subjects/data/models/lecture.dart';
import 'package:med_team2/features/subjects/data/models/subject.dart';
import 'package:med_team2/features/subjects/data/models/subject_details.dart';
import 'package:med_team2/features/subjects/data/subjects_repository.dart';
import 'package:med_team2/features/subjects/presentation/screens/subject_details_screen.dart';
import 'package:med_team2/features/subjects/presentation/widgets/lecture_paper.dart';
import 'package:iconsax/iconsax.dart';
import 'package:mocktail/mocktail.dart';

class _Repo extends Mock implements SubjectsRepository {}

class _Session extends MockCubit<SessionState> implements SessionCubit {}

class _Reviews extends Mock implements ReviewsRepository {}

class _Reminders extends Mock implements ReminderService {}

const _longTitle = 'مداواة الأسنان الترميمية والتجميلية المتقدمة';

const _subject = Subject(
  id: 7,
  title: _longTitle,
  lecturesCount: 2,
  examsCount: 2,
);

const _longText =
    'وصف المادة يشرح محاورها وأهدافها وطريقة دراستها خلال الفصل الدراسي. '
    'وصف المادة يشرح محاورها وأهدافها وطريقة دراستها خلال الفصل الدراسي. '
    'وصف المادة يشرح محاورها وأهدافها وطريقة دراستها خلال الفصل الدراسي. '
    'وصف المادة يشرح محاورها وأهدافها وطريقة دراستها خلال الفصل الدراسي.';

const _details = SubjectDetails(
  subject: _subject,
  isSubscribed: false,
  // Long enough for the About tab to scroll.
  description: _longText,
  professors: [
    Professor(id: 1, name: 'د. أحمد', description: 'أستاذ المداواة'),
  ],
  lectures: [
    Lecture(
      id: 1,
      subjectId: 7,
      title: 'المحاضرة الأولى',
      pageCount: 12,
      canAccess: true,
    ),
    Lecture(
      id: 2,
      subjectId: 7,
      title: 'المحاضرة الثانية',
      pageCount: 9,
      canAccess: false,
    ),
  ],
  exams: [
    ExamSummary(
      id: 1,
      title: 'اختبار تجريبي',
      questionsCount: 20,
      canAccess: true,
    ),
    ExamSummary(id: 2, title: 'الامتحان النهائي', questionsCount: 50),
  ],
  totalPages: 21,
);

/// The real Cairo font, so text widths match the phone (the test default,
/// Ahem, draws every letter as a full square).
Future<void> _loadCairo() async {
  final loader = FontLoader('Cairo');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    loader.addFont(rootBundle.load('assets/fonts/Cairo-$w.ttf'));
  }
  await loader.load();
}

/// Scrolled to the end, [last] ends right above the bottom bar: the header
/// never collapses past the content and leaves an empty gap.
Future<void> _expectNoGap(
  WidgetTester tester,
  Finder last,
  String where, {
  bool mustScroll = false,
}) async {
  final scrollable = find
      .byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      )
      .first;
  final position = tester.state<ScrollableState>(scrollable).position;
  if (mustScroll) {
    expect(
      position.maxScrollExtent,
      greaterThan(0),
      reason: 'the $where tab should scroll',
    );
  }
  if (position.maxScrollExtent == 0) return; // fits: nothing collapses
  position.jumpTo(position.maxScrollExtent);
  await tester.pump();
  final gap = tester.getRect(scrollable).bottom - tester.getRect(last).bottom;
  expect(gap, lessThan(60), reason: 'gap under the $where content: $gap');
  position.jumpTo(0);
  await tester.pump();
}

void main() {
  setUpAll(_loadCairo);

  setUp(() {
    final repo = _Repo();
    when(() => repo.cachedDetails(7)).thenReturn(_details);
    when(() => repo.fetchDetails(7)).thenAnswer((_) async => _details);
    sl.registerSingleton<SubjectsRepository>(repo);
    final reviews = _Reviews();
    when(reviews.cached).thenReturn(const []);
    when(reviews.fetchAll).thenAnswer((_) async => const []);
    sl
      ..registerSingleton<ReviewsRepository>(reviews)
      ..registerSingleton<ReminderService>(_Reminders());
  });
  tearDown(sl.reset);

  for (final ios in [false, true]) {
    testWidgets(
      '${ios ? 'iOS' : 'Android'}: subscribed subjects have no activation UI',
      (tester) async {
        debugDefaultTargetPlatformOverride = ios
            ? TargetPlatform.iOS
            : TargetPlatform.android;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        final repo = sl<SubjectsRepository>();
        final subscribed = SubjectDetails(
          subject: _subject.copyWith(isSubscribed: true),
          isSubscribed: true,
          description: _details.description,
          professors: _details.professors,
          lectures: [_details.lectures.first],
          exams: const [],
        );
        when(() => repo.cachedDetails(7)).thenReturn(subscribed);
        when(() => repo.fetchDetails(7)).thenAnswer((_) async => subscribed);
        final session = _Session();
        when(() => session.state).thenReturn(
          const SessionState.authenticated(
            AppUser(id: 20, name: 'طالب', phone: '0930000000'),
          ),
        );
        tester.view.physicalSize = const Size(1170, 2532);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(390, 844),
            builder: (_, _) => MaterialApp(
              theme: AppTheme.light(),
              home: Directionality(
                textDirection: TextDirection.rtl,
                child: BlocProvider<SessionCubit>.value(
                  value: session,
                  child: SubjectDetailsScreen(subject: subscribed.subject),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('اشترك الآن'), findsNothing);
        expect(find.text('تفعيل الاشتراك'), findsNothing);
        expect(find.byIcon(Iconsax.scan_barcode), findsNothing);
        expect(find.text('تواصل مع الإدارة'), findsOneWidget);
        expect(tester.takeException(), isNull);
        debugDefaultTargetPlatformOverride = null;
      },
    );
  }

  for (final textScale in [1.0, 1.3]) {
    testWidgets('iPad subject statistics fit at text scale $textScale', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(2064, 2752);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final session = _Session();
      when(() => session.state).thenReturn(
        const SessionState.authenticated(
          AppUser(id: 1, name: 'طالب', phone: '0930000000'),
        ),
      );
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (_, _) => MaterialApp(
            theme: AppTheme.light(),
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: BlocProvider<SessionCubit>.value(
                value: session,
                child: const SubjectDetailsScreen(subject: _subject),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('صفحة'), findsOneWidget);
      expect(
        tester.takeException(),
        isNull,
        reason: 'iPad statistics must not overflow',
      );
    });
  }

  for (final (platform, width, height, textScale) in [
    (TargetPlatform.android, 390.0, 844.0, 1.0),
    (TargetPlatform.android, 360.0, 740.0, 1.0),
    (TargetPlatform.android, 360.0, 740.0, 1.3),
    (TargetPlatform.iOS, 390.0, 844.0, 1.0),
  ]) {
    testWidgets('${platform.name} ${width}x$height, text x$textScale', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = platform;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      tester.view.physicalSize = Size(width * 3, height * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final session = _Session();
      when(() => session.state).thenReturn(
        const SessionState.authenticated(
          AppUser(id: 1, name: 'طالب', phone: '0930000000'),
        ),
      );

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (_, _) => MaterialApp(
            theme: AppTheme.light(),
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: BlocProvider<SessionCubit>.value(
                value: session,
                child: const SubjectDetailsScreen(subject: _subject),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'no overflow');

      // The full name under the photo, never cut.
      final title = tester.renderObject<RenderParagraph>(
        find.byWidgetPredicate(
          (w) => w is Text && w.data == _longTitle && w.maxLines == 3,
        ),
      );
      expect(title.didExceedMaxLines, isFalse);

      // Back sits on the right in Arabic.
      final back = tester.getCenter(find.byTooltip('رجوع'));
      expect(back.dx, greaterThan(width / 2));

      // Four tabs in one row, every label whole.
      for (final label in [
        'عن المادة',
        'المحاضرات',
        'الاختبارات',
        'أوراق المراجعة',
      ]) {
        final tab = find.descendant(
          of: find.byType(TabBar),
          matching: find.text(label),
        );
        expect(tab, findsOneWidget);
        expect(
          tester.renderObject<RenderParagraph>(tab).didExceedMaxLines,
          isFalse,
        );
        final rect = tester.getRect(tab);
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(width));
      }

      // The numbers sit under "عن المادة", not on the photo.
      for (final n in ['2', '21']) {
        expect(find.text(n), findsWidgets);
      }
      expect(find.text('صفحة'), findsOneWidget);

      // Not subscribed: subscribing is pinned at the bottom with a chat
      // button beside it; no "subscribed" badge anywhere.
      expect(
        tester.getRect(find.text('اشترك الآن')).bottom,
        greaterThan(height - 80),
      );
      expect(
        tester.getRect(find.byTooltip('تواصل مع الإدارة')).bottom,
        greaterThan(height - 80),
      );
      expect(find.textContaining('مشترك'), findsNothing);

      // The doctor's name is centred beside the photo.
      await tester.scrollUntilVisible(
        find.text('د. أحمد'),
        100,
        scrollable: find
            .byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            )
            .first,
      );
      final name = tester.getCenter(find.text('د. أحمد'));
      final photo = tester.getCenter(find.byIcon(Iconsax.user));
      expect((name.dy - photo.dy).abs(), lessThan(14));

      await _expectNoGap(
        tester,
        find.text('أستاذ المداواة'),
        'about',
        mustScroll: true,
      );

      // Lectures: one row each, the locked one marked.
      await tester.tap(
        find.descendant(
          of: find.byType(TabBar),
          matching: find.text('المحاضرات'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(LecturePaperTile), findsNWidgets(2));
      expect(
        find.text('9 صفحة'),
        findsOneWidget,
        reason: 'no "مقفلة" word after the pages',
      );
      expect(find.byIcon(Iconsax.lock), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _expectNoGap(tester, find.text('9 صفحة'), 'lectures');

      // Exams: one card each.
      await tester.tap(
        find.descendant(
          of: find.byType(TabBar),
          matching: find.text('الاختبارات'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AccentTile), findsNWidgets(2));
      expect(tester.takeException(), isNull);

      // Review sheets: none yet.
      await tester.tap(
        find.descendant(
          of: find.byType(TabBar),
          matching: find.text('أوراق المراجعة'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('لا توجد أوراق مراجعة'), findsOneWidget);
      expect(tester.takeException(), isNull);
      debugDefaultTargetPlatformOverride = null;
    });
  }
}
