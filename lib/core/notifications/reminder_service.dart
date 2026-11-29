import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import 'task_alarm.dart';

/// Local reminders for daily tasks. Scheduled by the OS, so they fire with
/// the app closed; cancelled on sign-out so the next account never receives
/// someone else's reminders.
class ReminderService {
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _channel = AndroidNotificationDetails(
    'task_reminders',
    'تذكير المهام',
    channelDescription: 'تنبيهات المهام اليومية',
    importance: Importance.max,
    priority: Priority.high,
    icon: '@drawable/ic_stat_logo',
    color: Color(0xFF10545B),
  );

  static const _details = NotificationDetails(android: _channel, iOS: DarwinNotificationDetails());

  Future<void> init() async {
    if (_ready || kIsWeb) return;
    await TaskAlarm.initTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_stat_logo'),
        iOS: DarwinInitializationSettings(),
      ),
      onDidReceiveNotificationResponse: handleForegroundResponse,
      onDidReceiveBackgroundNotificationResponse: taskAlarmBackgroundAction,
    );
    _ready = true;
  }

  /// A task alarm's buttons, when the app happens to be running. (PushService
  /// initializes the same plugin later and forwards here too.)
  static void handleForegroundResponse(NotificationResponse response) {
    if (response.actionId == TaskAlarm.doneAction || response.actionId == TaskAlarm.snoozeAction) {
      unawaited(taskAlarmBackgroundAction(response));
    }
  }

  /// A daily task's reminder: an alarm that rings until answered.
  Future<void> scheduleTaskAlarm({
    required int taskId,
    required String title,
    required String body,
    required DateTime at,
  }) async {
    if (kIsWeb) return;
    await init();
    if (!at.isAfter(DateTime.now())) return;
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final canExact = await android?.canScheduleExactNotifications() ?? true;
    await _plugin.zonedSchedule(
      id: taskId,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(at, tz.local),
      notificationDetails: TaskAlarm.ringingDetails,
      androidScheduleMode: canExact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle,
      payload: TaskAlarm.payload(taskId: taskId, title: title, body: body),
    );
  }

  /// The app is in front: any ringing task alarm goes quiet, keeping the
  /// reminder and its buttons in the notification shade.
  Future<void> silenceRinging() async {
    if (kIsWeb) return;
    await init();
    final List<ActiveNotification> active;
    try {
      active = await _plugin.getActiveNotifications();
    } catch (_) {
      return;
    }
    for (final n in active.where(TaskAlarm.isRinging)) {
      final id = n.id;
      if (id == null) continue;
      await _plugin.cancel(id: id);
      await _plugin.show(
        id: id,
        title: n.title,
        body: n.body,
        notificationDetails: TaskAlarm.quietDetails,
        payload: n.payload,
      );
    }
  }

  /// Keeps task alarms silent while the app is open: when it comes to the
  /// front, and every few seconds while it stays there (an alarm can fire
  /// with the app already open). [onAlarmAnswered] runs when a button was
  /// pressed on an alarm meanwhile, so the tasks can be reloaded.
  void silenceWhileOpen({required VoidCallback onAlarmAnswered}) {
    if (kIsWeb) return;
    WidgetsBinding.instance.addObserver(_ForegroundSilencer(this, onAlarmAnswered));
  }

  Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    await init();
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    final granted =
        await android?.requestNotificationsPermission() ?? await ios?.requestPermissions(alert: true, badge: true, sound: true) ?? false;
    await android?.requestExactAlarmsPermission();
    return granted;
  }

  Future<void> schedule({required int id, required String title, required String body, required DateTime at}) async {
    if (kIsWeb) return;
    await init();
    if (!at.isAfter(DateTime.now())) return;

    // Exact alarms need a permission Android 14 does not grant by default;
    // fall back to an inexact (still reliable, a few minutes late) alarm.
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final canExact = await android?.canScheduleExactNotifications() ?? true;

    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(at, tz.local),
      notificationDetails: _details,
      androidScheduleMode: canExact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  Future<void> cancel(int id) async {
    if (kIsWeb) return;
    await init();
    await _plugin.cancel(id: id);
  }

  Future<void> cancelAll() async {
    if (kIsWeb) return;
    await init();
    await _plugin.cancelAll();
  }
}

class _ForegroundSilencer with WidgetsBindingObserver {
  _ForegroundSilencer(this._reminders, this._onAlarmAnswered) {
    _start();
  }

  final ReminderService _reminders;
  final VoidCallback _onAlarmAnswered;
  Timer? _timer;

  void _start() {
    _check();
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => _reminders.silenceRinging());
  }

  Future<void> _check() async {
    await _reminders.silenceRinging();
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload(); // written by the background isolate
    if (prefs.getBool(TaskAlarm.actedKey) ?? false) {
      await prefs.remove(TaskAlarm.actedKey);
      _onAlarmAnswered();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _start();
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      // Outside the app the alarm should ring.
      _timer?.cancel();
    }
  }
}
