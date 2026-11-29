import 'dart:io';
import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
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
import 'package:med_team2/core/state/simple_cubits.dart';
import 'package:med_team2/core/storage/app_prefs.dart';
import 'package:med_team2/core/theme/app_theme.dart';
import 'package:med_team2/features/chat/data/chat_repository.dart';
import 'package:med_team2/features/chat/data/chat_unread.dart';
import 'package:med_team2/features/notifications/data/notifications_repository.dart';
import 'package:med_team2/features/settings/presentation/screens/settings_screen.dart';
import 'package:med_team2/features/tasks/presentation/cubit/tasks_cubit.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Session extends MockCubit<SessionState> implements SessionCubit {}

class _Tasks extends MockCubit<TasksState> implements TasksCubit {}

class _ChatRepo extends Mock implements ChatRepository {}

class _Notifications extends Mock implements NotificationsRepository {}

const _volunteer = AppUser(
  id: 1,
  name: 'المؤيد شوين',
  phone: '+963958953255',
  university: 'جامعة دمشق',
  volunteerSubjects: [
    VolunteerSubject(id: 2, title: 'مداواة الأسنان الترميمية 1'),
    VolunteerSubject(id: 7, title: 'فيزيولوجيا'),
  ],
);

final _key = GlobalKey();

Future<_Session> _pump(WidgetTester tester, SessionState state) async {
  final session = _Session();
  when(() => session.state).thenReturn(state);
  final prefs = AppPrefs(await SharedPreferences.getInstance());
  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: RepaintBoundary(
          key: _key,
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: MultiBlocProvider(
              providers: [
                BlocProvider<SessionCubit>.value(value: session),
                BlocProvider(create: (_) => ThemeCubit(prefs)),
              ],
              child: const SettingsScreen(),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return session;
}

Future<void> _snap(WidgetTester tester, String name) async {
  final out = Platform.environment['OUT'];
  if (out == null) return;
  await tester.runAsync(() async {
    final boundary =
        _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('${out}_$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

NotificationsRepository _notifications() {
  final repo = _Notifications();
  when(() => repo.unread).thenReturn(ValueNotifier(0));
  when(repo.checkUnread).thenAnswer((_) async {});
  return repo;
}

void main() {
  setUpAll(() async {
    final loader = FontLoader('Cairo');
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
      loader.addFont(rootBundle.load('assets/fonts/Cairo-$w.ttf'));
    }
    await loader.load();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    sl
      ..registerSingleton<AppPrefs>(AppPrefs(prefs))
      ..registerSingleton<ChatUnread>(ChatUnread(_ChatRepo(), prefs))
      ..registerSingleton<ReminderService>(ReminderService())
      ..registerSingleton<TasksCubit>(_Tasks())
      ..registerSingleton<NotificationsRepository>(_notifications());
  });
  tearDown(sl.reset);

  for (final (width, height, textScale) in [
    (390.0, 844.0, 1.0),
    (360.0, 740.0, 1.0),
    (360.0, 740.0, 1.3),
  ]) {
    testWidgets('volunteer at ${width}x$height, text x$textScale', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width * 2, height * 2);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await _pump(tester, const SessionState.authenticated(_volunteer));
      expect(tester.takeException(), isNull, reason: 'no overflow');
      await _snap(tester, '${width.toInt()}_$textScale');

      // The student's card and the volunteer's two places.
      expect(find.text('المؤيد شوين'), findsOneWidget);
      expect(find.text('مواد الأرشيف'), findsOneWidget);
      expect(find.text('ملاحظاتي'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('تسجيل الخروج'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('تواصل مع الإدارة'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a student who volunteers in nothing sees no volunteer places', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await _pump(
      tester,
      const SessionState.authenticated(
        AppUser(id: 2, name: 'طالب', phone: '0930000000'),
      ),
    );
    expect(find.text('مواد الأرشيف'), findsNothing);
    expect(find.text('ملاحظاتي'), findsNothing);
  });

  for (final confirm in [false, true]) {
    testWidgets('account deletion ${confirm ? 'confirmed' : 'cancelled'}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(780, 1688);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final session = await _pump(
        tester,
        const SessionState.authenticated(_volunteer),
      );
      when(session.deleteAccount).thenAnswer((_) async {});
      await tester.scrollUntilVisible(
        find.text('حذف الحساب'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('حذف الحساب'));
      await tester.pumpAndSettle();
      expect(find.text('حذف الحساب نهائياً'), findsOneWidget);
      verifyNever(session.deleteAccount);

      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(confirm ? 'حذف الحساب' : 'إلغاء'),
        ),
      );
      await tester.pumpAndSettle();
      if (confirm) {
        verify(session.deleteAccount).called(1);
      } else {
        verifyNever(session.deleteAccount);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a guest is asked to sign in', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await _pump(tester, const SessionState.guest());
    expect(find.text('أنت تتصفح كزائر'), findsOneWidget);
    expect(find.text('تسجيل الخروج'), findsNothing);
    await _snap(tester, 'guest');
  });
}
