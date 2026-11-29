import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/notifications/reminder_service.dart';
import '../../../../core/storage/app_prefs.dart';
import 'tasks_cubit.dart';

/// The "تذكيرات المهام" switch. Turning it on asks for the notification
/// permission; turning it off cancels every scheduled reminder.
class RemindersCubit extends Cubit<bool> {
  RemindersCubit(this._prefs, this._reminders, this._tasks) : super(_prefs.remindersEnabled);

  final AppPrefs _prefs;
  final ReminderService _reminders;
  final TasksCubit _tasks;

  /// Returns a message to show when the permission was refused.
  Future<String?> setEnabled(bool enabled) async {
    String? warning;
    if (enabled && !await _reminders.requestPermission()) {
      warning = 'اسمح للتطبيق بإرسال الإشعارات من إعدادات الجهاز حتى تصلك التذكيرات';
    }
    await _prefs.setRemindersEnabled(enabled);
    emit(enabled);
    await _tasks.applyReminderPreference();
    return warning;
  }
}
