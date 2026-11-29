import 'dart:ui' show Color;

import 'package:equatable/equatable.dart';

import '../../../core/utils/json_x.dart';

class StudyTask extends Equatable {
  const StudyTask({
    required this.id,
    required this.title,
    required this.description,
    required this.scheduledAt,
    this.remindAt,
    this.color = '#10545B',
    this.isCompleted = false,
  });

  /// The colour tasks had before colours could be picked (shown as no tint).
  static const defaultColor = '#10545B';

  /// Pastel colours offered in the task form, the archive folders' family.
  static const palette = ['#C6B6F7', '#6FD3A2', '#FBE27C', '#FFB98E', '#9CCBF7', '#F7A8C6', '#8ED8D3'];

  /// [color] as a Flutter colour (the default teal if it can't be read).
  static Color parseColor(String hex) {
    final value = int.tryParse(hex.replaceFirst('#', ''), radix: 16);
    return value == null ? const Color(0xFF10545B) : Color(0xFF000000 | value);
  }

  bool get hasCustomColor => color.toUpperCase() != defaultColor;

  final int id;
  final String title;
  final String description;

  /// Local time.
  final DateTime scheduledAt;
  final DateTime? remindAt;
  final String color;
  final bool isCompleted;

  bool isOn(DateTime day) =>
      scheduledAt.year == day.year && scheduledAt.month == day.month && scheduledAt.day == day.day;

  bool get isOverdue => !isCompleted && scheduledAt.isBefore(DateTime.now());

  /// Minutes before the task the reminder fires (null = no reminder).
  int? get reminderMinutes {
    final r = remindAt;
    if (r == null) return null;
    final diff = scheduledAt.difference(r).inMinutes;
    return diff > 0 ? diff : null;
  }

  factory StudyTask.fromJson(Map<String, dynamic> json) => StudyTask(
        id: json.integer('id'),
        title: json.string('title'),
        description: json.stringOrNull('description') ?? json.string('desc'),
        scheduledAt: json.date('scheduled_at') ?? DateTime.now(),
        remindAt: json.date('remind_at'),
        color: json.stringOrNull('color') ?? '#10545B',
        isCompleted: json.boolean('is_completed'),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'scheduled_at': scheduledAt.toUtc().toIso8601String(),
        'remind_at': remindAt?.toUtc().toIso8601String(),
        'color': color,
        'is_completed': isCompleted,
      };

  StudyTask copyWith({bool? isCompleted}) => StudyTask(
        id: id,
        title: title,
        description: description,
        scheduledAt: scheduledAt,
        remindAt: remindAt,
        color: color,
        isCompleted: isCompleted ?? this.isCompleted,
      );

  @override
  List<Object?> get props => [id, title, description, scheduledAt, remindAt, color, isCompleted];
}
