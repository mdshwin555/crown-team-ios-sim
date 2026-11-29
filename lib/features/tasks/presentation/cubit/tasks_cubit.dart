import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/notifications/reminder_service.dart';
import '../../../../core/session/session_cubit.dart';
import '../../../../core/session/session_state.dart';
import '../../../../core/state/resource_cubit.dart';
import '../../../../core/storage/app_prefs.dart';
import '../../data/task.dart';
import '../../data/tasks_repository.dart';

class TasksState extends Equatable {
  TasksState({this.status = LoadStatus.initial, this.tasks = const [], DateTime? selectedDay, this.error})
      : selectedDay = _dayOf(selectedDay ?? DateTime.now());

  final LoadStatus status;
  final List<StudyTask> tasks;
  final DateTime selectedDay;
  final String? error;

  static DateTime _dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

  List<StudyTask> tasksOn(DateTime day) =>
      tasks.where((t) => t.isOn(day)).toList()..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

  List<StudyTask> get selectedTasks => tasksOn(selectedDay);

  int completedOn(DateTime day) => tasksOn(day).where((t) => t.isCompleted).length;

  TasksState copyWith({LoadStatus? status, List<StudyTask>? tasks, DateTime? selectedDay, String? error}) => TasksState(
        status: status ?? this.status,
        tasks: tasks ?? this.tasks,
        selectedDay: selectedDay ?? this.selectedDay,
        error: error,
      );

  @override
  List<Object?> get props => [status, tasks, selectedDay, error];
}

/// Daily study tasks with OS-scheduled reminders. App-scoped (home card and
/// tasks tab share it); reset and re-scheduled for each account.
class TasksCubit extends Cubit<TasksState> {
  TasksCubit({
    required this._repository,
    required this._reminders,
    required this._prefs,
    required SessionCubit session,
  })  : super(TasksState()) {
    _sessionSub = session.stream.listen(_onSession);
    _onSession(session.state);
    // Tasks whose time has passed are closed automatically, as before.
    _autoComplete = Timer.periodic(const Duration(seconds: 30), (_) => _completeElapsed());
  }

  final TasksRepository _repository;
  final ReminderService _reminders;
  final AppPrefs _prefs;
  late final StreamSubscription<SessionState> _sessionSub;
  late final Timer _autoComplete;
  final Set<int> _autoCompleting = {};
  int? _userId;

  void _onSession(SessionState session) {
    final id = session.isAuthenticated ? session.user!.id : null;
    if (id == _userId) return;
    _userId = id;
    _autoCompleting.clear();
    emit(TasksState());
    if (id != null) load();
  }

  Future<void> load() async {
    if (_userId == null) return;
    final cached = state.tasks.isNotEmpty ? state.tasks : (_repository.cached() ?? const <StudyTask>[]);
    emit(state.copyWith(status: cached.isEmpty ? LoadStatus.loading : LoadStatus.success, tasks: cached));
    try {
      var tasks = await _repository.fetchAll();
      if (isClosed) return;
      tasks = await _sendPendingDone(tasks);
      emit(state.copyWith(status: LoadStatus.success, tasks: tasks));
      await _rescheduleAll(tasks);
    } on ApiException catch (e) {
      if (isClosed) return;
      if (cached.isNotEmpty) {
        emit(state.copyWith(status: LoadStatus.success, error: e.message));
      } else if (e.isNetwork) {
        // Nothing local yet: keep loading; AppRefresher reloads when the
        // connection returns.
        emit(state.copyWith(status: LoadStatus.loading));
      } else {
        emit(state.copyWith(status: LoadStatus.failure, error: e.message));
      }
    }
  }

  /// "تمت" pressed on an alarm while offline: marked done now.
  Future<List<StudyTask>> _sendPendingDone(List<StudyTask> tasks) async {
    final pending = await _prefs.takePendingDoneTasks();
    if (pending.isEmpty) return tasks;
    final byId = {for (final t in tasks) t.id: t};
    for (final id in pending) {
      final task = byId[id];
      if (task == null || task.isCompleted) continue;
      try {
        byId[id] = await _repository.toggle(id);
      } on ApiException {
        // Still offline: the student can tick it in the app.
      }
    }
    return tasks.map((t) => byId[t.id]!).toList();
  }

  void selectDay(DateTime day) => emit(state.copyWith(selectedDay: day));

  /// Returns an error message, or null on success.
  Future<String?> save({
    StudyTask? existing,
    required String title,
    required String description,
    required DateTime scheduledAt,
    int? reminderMinutes,
    String color = StudyTask.defaultColor,
  }) async {
    final remindAt = reminderMinutes == null ? null : scheduledAt.subtract(Duration(minutes: reminderMinutes));
    final validRemindAt = remindAt != null && remindAt.isAfter(DateTime.now()) ? remindAt : null;
    try {
      final saved = existing == null
          ? await _repository.create(
              title: title, description: description, scheduledAt: scheduledAt, remindAt: validRemindAt, color: color)
          : await _repository.update(existing.id,
              title: title, description: description, scheduledAt: scheduledAt, remindAt: validRemindAt, color: color);
      _upsert(saved);
      await _schedule(saved);
      emit(state.copyWith(selectedDay: saved.scheduledAt));
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  Future<String?> toggle(StudyTask task) async {
    final toggled = task.copyWith(isCompleted: !task.isCompleted);
    _upsert(toggled);
    try {
      final updated = await _repository.toggle(task.id);
      _upsert(updated);
      await _schedule(updated);
      return null;
    } on ApiException catch (e) {
      if (e.isNetwork) {
        // Offline: the tick stays, saved here, and the server catches up later.
        await _repository.toggleOffline(task.id);
        await _repository.saveLocal(state.tasks);
        await _schedule(toggled);
        return null;
      }
      _upsert(task);
      return e.message;
    }
  }

  Future<String?> delete(StudyTask task) async {
    final before = state.tasks;
    emit(state.copyWith(tasks: before.where((t) => t.id != task.id).toList()));
    try {
      await _repository.delete(task.id);
      await _reminders.cancel(task.id);
      await _repository.saveLocal(state.tasks);
      return null;
    } on ApiException catch (e) {
      if (e.isNetwork) {
        // Offline: gone here now, deleted on the server later.
        await _repository.deleteOffline(task.id);
        await _reminders.cancel(task.id);
        await _repository.saveLocal(state.tasks);
        return null;
      }
      emit(state.copyWith(tasks: before));
      return e.message;
    }
  }

  void _upsert(StudyTask task) {
    final exists = state.tasks.any((t) => t.id == task.id);
    final tasks = exists ? [for (final t in state.tasks) t.id == task.id ? task : t] : [...state.tasks, task];
    emit(state.copyWith(tasks: tasks));
    _repository.saveLocal(tasks);
  }

  Future<void> _schedule(StudyTask task) async {
    await _reminders.cancel(task.id);
    final at = task.remindAt;
    if (!_prefs.remindersEnabled || task.isCompleted || at == null) return;
    // An alarm: rings until "تمت" or "أجّل" (see TaskAlarm).
    await _reminders.scheduleTaskAlarm(
      taskId: task.id,
      title: '⏰ ${task.title}',
      body: task.description.isEmpty ? 'حان وقت المهمة' : task.description,
      at: at,
    );
  }

  Future<void> _rescheduleAll(List<StudyTask> tasks) async {
    for (final task in tasks) {
      await _schedule(task);
    }
  }

  /// Called when the reminders switch changes in the settings.
  Future<void> applyReminderPreference() async {
    if (_prefs.remindersEnabled) {
      await _rescheduleAll(state.tasks);
    } else {
      await _reminders.cancelAll();
    }
  }

  Future<void> _completeElapsed() async {
    if (_userId == null) return;
    final now = DateTime.now();
    for (final task in state.tasks) {
      if (!task.isCompleted && task.scheduledAt.isBefore(now) && _autoCompleting.add(task.id)) {
        await toggle(task);
      }
    }
  }

  @override
  Future<void> close() async {
    _autoComplete.cancel();
    await _sessionSub.cancel();
    return super.close();
  }
}
