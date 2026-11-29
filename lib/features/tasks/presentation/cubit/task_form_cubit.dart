import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/task.dart';
import 'tasks_cubit.dart';

class TaskFormState extends Equatable {
  const TaskFormState({
    required this.day,
    required this.hour,
    required this.minute,
    this.reminderMinutes,
    this.color = StudyTask.defaultColor,
    this.saving = false,
    this.error,
    this.saved = false,
  });

  final DateTime day;
  final int hour;
  final int minute;

  /// Minutes before the task; null means no reminder.
  final int? reminderMinutes;
  final String color;
  final bool saving;
  final String? error;
  final bool saved;

  DateTime get scheduledAt => DateTime(day.year, day.month, day.day, hour, minute);

  TaskFormState copyWith({
    DateTime? day,
    int? hour,
    int? minute,
    int? reminderMinutes,
    bool clearReminder = false,
    String? color,
    bool? saving,
    String? error,
    bool? saved,
  }) =>
      TaskFormState(
        day: day ?? this.day,
        hour: hour ?? this.hour,
        minute: minute ?? this.minute,
        reminderMinutes: clearReminder ? null : (reminderMinutes ?? this.reminderMinutes),
        color: color ?? this.color,
        saving: saving ?? this.saving,
        error: error,
        saved: saved ?? this.saved,
      );

  @override
  List<Object?> get props => [day, hour, minute, reminderMinutes, color, saving, error, saved];
}

class TaskFormCubit extends Cubit<TaskFormState> {
  TaskFormCubit(this._tasks, {this.existing, DateTime? day})
      : super(_initial(existing, day ?? _tasks.state.selectedDay)) {
    titleController.text = existing?.title ?? '';
    descriptionController.text = existing?.description ?? '';
  }

  static const reminderOptions = [5, 10, 15, 30, 60, 120, 240, 1440];

  final TasksCubit _tasks;
  final StudyTask? existing;
  final formKey = GlobalKey<FormState>();
  final titleController = TextEditingController();
  final descriptionController = TextEditingController();

  bool get isEdit => existing != null;

  static TaskFormState _initial(StudyTask? task, DateTime day) {
    if (task != null) {
      return TaskFormState(
        day: task.scheduledAt,
        hour: task.scheduledAt.hour,
        minute: task.scheduledAt.minute,
        reminderMinutes: task.reminderMinutes,
        color: task.color,
      );
    }
    final now = DateTime.now();
    final suggested = now.add(const Duration(hours: 1));
    final isToday = day.year == now.year && day.month == now.month && day.day == now.day;
    return TaskFormState(
      day: day,
      hour: isToday ? suggested.hour : 9,
      minute: isToday ? suggested.minute : 0,
      color: StudyTask.palette.first,
    );
  }

  void setDay(DateTime day) => emit(state.copyWith(day: day));

  void setTime(int hour, int minute) => emit(state.copyWith(hour: hour, minute: minute));

  void setColor(String color) => emit(state.copyWith(color: color));

  void setReminder(int? minutes) =>
      emit(minutes == null ? state.copyWith(clearReminder: true) : state.copyWith(reminderMinutes: minutes));

  Future<void> save() async {
    if (state.saving || !(formKey.currentState?.validate() ?? false)) return;
    if (!state.scheduledAt.isAfter(DateTime.now())) {
      emit(state.copyWith(error: 'وقت المهمة يجب أن يكون في المستقبل'));
      return;
    }

    emit(state.copyWith(saving: true));
    final error = await _tasks.save(
      existing: existing,
      title: titleController.text.trim(),
      description: descriptionController.text.trim(),
      scheduledAt: state.scheduledAt,
      reminderMinutes: state.reminderMinutes,
      color: state.color,
    );
    if (isClosed) return;
    emit(error == null ? state.copyWith(saving: false, saved: true) : state.copyWith(saving: false, error: error));
  }

  @override
  Future<void> close() {
    titleController.dispose();
    descriptionController.dispose();
    return super.close();
  }
}
