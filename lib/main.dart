import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:screen_protector/screen_protector.dart';

import 'app.dart';
import 'core/device/screen_orientation.dart';
import 'core/di/injection.dart';
import 'core/lifecycle/app_refresher.dart';
import 'core/notifications/push_service.dart';
import 'core/notifications/reminder_service.dart';
import 'core/routing/app_router.dart';
import 'core/session/session_cubit.dart';
import 'features/favorites/presentation/cubit/favorites_cubit.dart';
import 'features/subjects/presentation/cubit/subjects_cubit.dart';
import 'features/tasks/presentation/cubit/tasks_cubit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ScreenOrientation.portraitOnly();
  await initializeDateFormatting('ar');
  await configureDependencies();
  await _protectScreen();
  await sl<ReminderService>().init();
  // Task alarms ring only outside the app; when one was answered from the
  // notification, the tasks reload to show it.
  sl<ReminderService>().silenceWhileOpen(onAlarmAnswered: () => unawaited(sl<TasksCubit>().load()));

  final session = sl<SessionCubit>();
  final router = buildRouter(session);
  _allowScreenshotsFor(session);

  AppRefresher(
    session: session,
    subjects: sl<SubjectsCubit>(),
    tasks: sl<TasksCubit>(),
    favorites: sl<FavoritesCubit>(),
    outbox: sl(),
    prefetch: sl(),
  ).start();

  runApp(CrownApp(router: router));
  unawaited(session.restore(minimum: const Duration(milliseconds: 1400)));
  // After ReminderService.init: both share the local notifications plugin and
  // this one registers the tap handler (opens the chat).
  unawaited(PushService(api: sl(), session: session, unread: sl(), notifications: sl()).init(router));
}

/// Lectures and exams must not be captured: screenshots and screen recording
/// are blocked for the whole app (Android FLAG_SECURE, iOS secure view), and
/// the app switcher shows a blank card.
Future<void> _protectScreen({bool on = true}) async {
  if (kIsWeb) return;
  // Preview copy only: iOS screen protection makes the Simulator window black in
  // captures, so the streamed preview would show nothing. The real project keeps
  // this always on; here it is opt-out for the simulator run only.
  if (const bool.fromEnvironment('DISABLE_SCREEN_PROTECTION')) return;
  try {
    if (on) {
      await ScreenProtector.preventScreenshotOn();
      await ScreenProtector.protectDataLeakageOn();
    } else {
      await ScreenProtector.preventScreenshotOff();
      await ScreenProtector.protectDataLeakageOff();
    }
  } catch (_) {
    // Unsupported platform: nothing to protect.
  }
}

/// Accounts allowed to take screenshots (the app's own team, for designs and
/// support), by the last nine digits of the phone so 09.., 963.. and +963..
/// all match.
const _screenshotAllowed = {'958953288'};

/// Lifts the protection only while one of those accounts is signed in; any
/// other account, a guest or a sign-out puts it straight back.
void _allowScreenshotsFor(SessionCubit session) {
  bool? allowed;
  void apply(String? phone) {
    final digits = (phone ?? '').replaceAll(RegExp(r'\D'), '');
    final tail = digits.length >= 9 ? digits.substring(digits.length - 9) : digits;
    final next = _screenshotAllowed.contains(tail);
    if (next == allowed) return;
    allowed = next;
    unawaited(_protectScreen(on: !next));
  }

  apply(session.state.user?.phone);
  session.stream.listen((state) => apply(state.user?.phone));
}
