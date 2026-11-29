import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show Color, DartPluginRegistrant;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../device/device_id_service.dart';
import '../network/api_client.dart';
import '../network/api_endpoints.dart';
import '../storage/secure_store.dart';

/// A daily task's reminder as an alarm: it rings (the phone's alarm sound,
/// with vibration) over and over until the student presses "تمت" or
/// "أجّل 10 دقائق". Both work from the notification itself, without opening
/// the app. When the app is opened, the ringing stops ([TaskAlarm.quietDetails]
/// replaces it) but the reminder and its buttons stay.
///
/// Native Android behaviour (FLAG_INSISTENT on an alarm-usage channel), so it
/// rings even with the app fully closed.
abstract final class TaskAlarm {
  static const doneAction = 'task_done';
  static const snoozeAction = 'task_snooze';
  static const snooze = Duration(minutes: 10);

  /// Task ids marked done from a notification while the server could not be
  /// reached; the app sends them on its next load.
  static const pendingDoneKey = 'task_alarm_pending_done';

  /// Set when a button was pressed on an alarm, so the app reloads the tasks
  /// next time it comes to the front.
  static const actedKey = 'task_alarm_acted';

  static const _ringingChannel = 'task_alarms';
  static const _icon = '@drawable/ic_stat_logo';
  static const _color = Color(0xFF10545B);

  /// Android's FLAG_INSISTENT: the sound repeats until the notification is
  /// answered or cancelled.
  static const _flagInsistent = 4;

  static const _actions = [
    AndroidNotificationAction(doneAction, 'تمت ✓'),
    AndroidNotificationAction(snoozeAction, 'أجّل 10 دقائق'),
  ];

  /// Ringing: alarm sound and vibration, repeated, cannot be swiped away.
  static NotificationDetails get ringingDetails => NotificationDetails(
        android: AndroidNotificationDetails(
          _ringingChannel,
          'منبّه المهام',
          channelDescription: 'يرن حتى تضغط "تمت" أو "أجّل"',
          importance: Importance.max,
          priority: Priority.max,
          category: AndroidNotificationCategory.alarm,
          audioAttributesUsage: AudioAttributesUsage.alarm,
          sound: const UriAndroidNotificationSound('content://settings/system/alarm_alert'),
          enableVibration: true,
          vibrationPattern: Int64List.fromList([0, 800, 400, 800]),
          additionalFlags: Int32List.fromList([_flagInsistent]),
          ongoing: true,
          autoCancel: false,
          visibility: NotificationVisibility.public,
          icon: _icon,
          color: _color,
          actions: _actions,
        ),
        iOS: const DarwinNotificationDetails(interruptionLevel: InterruptionLevel.timeSensitive),
      );

  /// The same reminder without sound, once the app has been opened.
  static const NotificationDetails quietDetails = NotificationDetails(
    // Its own channel: Android never lets a channel's sound change, and the
    // older "task_reminders" one rings.
    android: AndroidNotificationDetails(
      'task_alarms_quiet',
      'منبّه المهام (صامت)',
      channelDescription: 'التذكير بعد فتح التطبيق، بلا صوت',
      importance: Importance.low,
      priority: Priority.low,
      playSound: false,
      enableVibration: false,
      onlyAlertOnce: true,
      icon: _icon,
      color: _color,
      actions: _actions,
    ),
  );

  static String payload({required int taskId, required String title, required String body}) =>
      jsonEncode({'kind': 'task_alarm', 'id': taskId, 'title': title, 'body': body});

  /// The task alarm's data, or null when the payload belongs to something else.
  static ({int id, String title, String body})? read(String? payload) {
    if (payload == null || !payload.contains('task_alarm')) return null;
    try {
      final map = jsonDecode(payload) as Map<String, dynamic>;
      if (map['kind'] != 'task_alarm') return null;
      return (id: map['id'] as int, title: '${map['title']}', body: '${map['body']}');
    } catch (_) {
      return null;
    }
  }

  static bool isRinging(ActiveNotification n) => n.channelId == _ringingChannel;

  static Future<void> initTimeZones() async {
    tz_data.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation('Asia/Damascus'));
    } catch (_) {
      // Keep the default location.
    }
  }
}

/// Runs in a background isolate when "تمت" or "أجّل" is pressed on a task
/// alarm, whether the app is open, in the background or closed.
@pragma('vm:entry-point')
Future<void> taskAlarmBackgroundAction(NotificationResponse response) async {
  final alarm = TaskAlarm.read(response.payload);
  if (alarm == null) return;
  DartPluginRegistrant.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool(TaskAlarm.actedKey, true);

  switch (response.actionId) {
    case TaskAlarm.snoozeAction:
      await TaskAlarm.initTimeZones();
      final plugin = FlutterLocalNotificationsPlugin();
      await plugin.initialize(
        settings: const InitializationSettings(android: AndroidInitializationSettings('@drawable/ic_stat_logo')),
      );
      final android = plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      final exact = await android?.canScheduleExactNotifications() ?? true;
      await plugin.zonedSchedule(
        id: alarm.id,
        title: alarm.title,
        body: alarm.body,
        scheduledDate: tz.TZDateTime.now(tz.local).add(TaskAlarm.snooze),
        notificationDetails: TaskAlarm.ringingDetails,
        androidScheduleMode: exact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle,
        payload: response.payload,
      );
    case TaskAlarm.doneAction:
      try {
        final api = ApiClient(
          secureStore: SecureStore(const FlutterSecureStorage(), prefs),
          deviceIds: DeviceIdService(prefs),
        );
        // Only incomplete tasks get an alarm, so the toggle marks it done.
        await api.post(ApiEndpoints.toggleTask(alarm.id));
      } catch (_) {
        // Offline: the app marks it done on its next load.
        final pending = prefs.getStringList(TaskAlarm.pendingDoneKey) ?? const [];
        await prefs.setStringList(TaskAlarm.pendingDoneKey, {...pending, '${alarm.id}'}.toList());
      }
  }
}
