import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:med_team2/core/notifications/task_alarm.dart';
import 'package:med_team2/core/storage/app_prefs.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('the payload carries the task, and other payloads are not task alarms', () {
    final payload = TaskAlarm.payload(taskId: 42, title: 'مراجعة', body: 'الفصل الأول');
    final alarm = TaskAlarm.read(payload)!;
    expect(alarm.id, 42);
    expect(alarm.title, 'مراجعة');
    expect(alarm.body, 'الفصل الأول');

    expect(TaskAlarm.read('chat'), isNull);
    expect(TaskAlarm.read('notifications'), isNull);
    expect(TaskAlarm.read(null), isNull);
  });

  test('ringing: alarm sound on a loop until answered, with done and snooze', () {
    final android = TaskAlarm.ringingDetails.android!;
    expect(android.additionalFlags, contains(4), reason: 'FLAG_INSISTENT: repeats until answered');
    expect(android.audioAttributesUsage, AudioAttributesUsage.alarm);
    expect(android.category, AndroidNotificationCategory.alarm);
    expect(android.ongoing, isTrue, reason: 'cannot be swiped away');
    expect(android.autoCancel, isFalse);
    expect(android.actions!.map((a) => a.id), [TaskAlarm.doneAction, TaskAlarm.snoozeAction]);
    expect(android.actions!.every((a) => !a.showsUserInterface), isTrue, reason: 'answered without opening the app');
  });

  test('quiet: same buttons, no sound, on its own channel', () {
    final ringing = TaskAlarm.ringingDetails.android!;
    final quiet = TaskAlarm.quietDetails.android!;
    expect(quiet.channelId, isNot(ringing.channelId));
    expect(quiet.channelId, isNot('task_reminders'), reason: 'that older channel rings');
    expect(quiet.playSound, isFalse);
    expect(quiet.enableVibration, isFalse);
    expect(quiet.additionalFlags, isNull);
    expect(quiet.actions!.map((a) => a.id), [TaskAlarm.doneAction, TaskAlarm.snoozeAction]);
  });

  test('"done" pressed offline is queued once, then taken', () async {
    SharedPreferences.setMockInitialValues({
      TaskAlarm.pendingDoneKey: ['7', '9'],
    });
    final prefs = AppPrefs(await SharedPreferences.getInstance());
    expect(await prefs.takePendingDoneTasks(), [7, 9]);
    expect(await prefs.takePendingDoneTasks(), isEmpty, reason: 'sent a single time');
  });
}
