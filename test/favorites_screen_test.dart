import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:med_team2/core/session/app_user.dart';
import 'package:med_team2/core/session/session_cubit.dart';
import 'package:med_team2/core/session/session_state.dart';
import 'package:med_team2/core/state/resource_cubit.dart';
import 'package:med_team2/core/theme/app_theme.dart';
import 'package:med_team2/core/widgets/arc_header.dart';
import 'package:med_team2/features/exams/data/exam_models.dart';
import 'package:med_team2/features/favorites/presentation/cubit/favorites_cubit.dart';
import 'package:med_team2/features/favorites/presentation/screens/favorites_screen.dart';
import 'package:mocktail/mocktail.dart';

class _Session extends MockCubit<SessionState> implements SessionCubit {}

class _Fav extends MockCubit<ResourceState<List<Question>>> implements FavoritesCubit {}

const _subject = 'مداواة الأسنان الترميمية 1';

Question _q(int i, String c) => Question(
    id: i,
    content: c,
    isFavorite: true,
    examTitle: 'تصنيف النخور والتحضيرات',
    subjectTitle: _subject,
    choices: const []);

void main() {
  setUpAll(() async {
    final loader = FontLoader('Cairo');
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
      loader.addFont(rootBundle.load('assets/fonts/Cairo-$w.ttf'));
    }
    await loader.load();
  });

  for (final (width, height, textScale) in [
    (390.0, 844.0, 1.0),
    (360.0, 740.0, 1.0),
    (360.0, 740.0, 1.3),
  ]) {
    testWidgets('favourites at ${width}x$height, text x$textScale', (tester) async {
      tester.view.physicalSize = Size(width * 2, height * 2);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final session = _Session();
      when(() => session.state).thenReturn(const SessionState.authenticated(AppUser(id: 1, name: 'ط', phone: '0')));
      final fav = _Fav();
      when(() => fav.state).thenReturn(ResourceState(status: LoadStatus.success, data: [
        _q(1, 'حسب تصنيف بلاك، الصنف الثاني يشمل نخور:'),
        _q(2, 'لتأمين ثبات ترميم الأملغم في حفرة الصنف الأول تكون الجدران الدهليزية واللسانية:'),
      ]));
      when(() => fav.remove(1)).thenAnswer((_) async => null);

      await tester.pumpWidget(ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          theme: AppTheme.light(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: MultiBlocProvider(
              providers: [
                BlocProvider<SessionCubit>.value(value: session),
                BlocProvider<FavoritesCubit>.value(value: fav),
              ],
              child: const FavoritesScreen(),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'no overflow');

      // The first card keeps clear of the arc's lowest point.
      final arcBottom = tester.getRect(find.byType(ArcHeader)).bottom;
      final firstChip = tester.getRect(find.text(_subject).first);
      expect(firstChip.top - arcBottom, greaterThan(20), reason: 'room under the arc');

      // The subject chip shows the whole name.
      for (final chip in tester.renderObjectList<RenderParagraph>(find.text(_subject))) {
        expect(chip.didExceedMaxLines, isFalse);
      }

      // Removing: the heart calls the cubit, with no snackbar.
      await tester.tap(find.byTooltip('إزالة من المفضلة').first);
      await tester.pumpAndSettle();
      verify(() => fav.remove(1)).called(1);
      expect(find.byType(SnackBar), findsNothing);
    });
  }

  testWidgets('the filter narrows the list to one subject, and back to all', (tester) async {
    final session = _Session();
    when(() => session.state).thenReturn(const SessionState.authenticated(AppUser(id: 1, name: 'ط', phone: '0')));
    final fav = _Fav();
    when(() => fav.state).thenReturn(ResourceState(status: LoadStatus.success, data: [
      _q(1, 'سؤال الترميمية الأول'),
      _q(2, 'سؤال الترميمية الثاني'),
      const Question(id: 3, content: 'سؤال الفيزيولوجيا', isFavorite: true, subjectTitle: 'الفيزيولوجيا', choices: []),
    ]));

    await tester.pumpWidget(ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, _) => MaterialApp(
        theme: AppTheme.light(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: MultiBlocProvider(
            providers: [
              BlocProvider<SessionCubit>.value(value: session),
              BlocProvider<FavoritesCubit>.value(value: fav),
            ],
            child: const FavoritesScreen(),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('سؤال الفيزيولوجيا'), findsOneWidget);

    // The sheet lists all and each subject with its count.
    await tester.tap(find.byTooltip('تصفية حسب المادة'));
    await tester.pumpAndSettle();
    expect(find.text('تصفية حسب المادة'), findsWidgets);
    expect(find.text('كل المواد'), findsOneWidget);
    final sheet = find.byType(BottomSheet);
    expect(find.descendant(of: sheet, matching: find.text('3')), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text('2')), findsOneWidget);

    await tester.tap(find.descendant(of: sheet, matching: find.text('الفيزيولوجيا')));
    await tester.pumpAndSettle();
    expect(find.text('سؤال الفيزيولوجيا'), findsOneWidget);
    expect(find.text('سؤال الترميمية الأول'), findsNothing);
    expect(find.text('سؤال الترميمية الثاني'), findsNothing);

    await tester.tap(find.byTooltip('تصفية حسب المادة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('كل المواد'));
    await tester.pumpAndSettle();
    expect(find.text('سؤال الترميمية الأول'), findsOneWidget);
    expect(find.text('سؤال الفيزيولوجيا'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
