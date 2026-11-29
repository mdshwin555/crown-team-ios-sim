import 'package:equatable/equatable.dart';

import '../../../core/utils/json_x.dart';

/// "ورقة مراجعة": a reminder the student writes from inside a lecture to
/// review it again on [reviewAt].
class ReviewSheet extends Equatable {
  const ReviewSheet({
    required this.id,
    required this.lectureId,
    required this.title,
    required this.reviewAt,
    this.description,
    this.lectureTitle,
    this.subjectId,
    this.subjectTitle,
    this.createdAt,
  });

  final int id;
  final int lectureId;
  final String title;
  final String? description;
  final DateTime reviewAt;
  final String? lectureTitle;
  final int? subjectId;
  final String? subjectTitle;
  final DateTime? createdAt;

  /// Due today or overdue: the student can evaluate it and schedule the next review.
  bool get isDue {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return !DateTime(reviewAt.year, reviewAt.month, reviewAt.day).isAfter(today);
  }

  factory ReviewSheet.fromJson(Map<String, dynamic> json) => ReviewSheet(
        id: json.integer('id'),
        lectureId: json.integer('lecture_id'),
        title: json.string('title'),
        description: json.stringOrNull('desc'),
        reviewAt: json.date('reviewed_at') ?? DateTime.now(),
        lectureTitle: json.stringOrNull('lecture_title'),
        subjectId: json.integerOrNull('subject_id'),
        subjectTitle: json.stringOrNull('subject_name'),
        createdAt: json.date('created_at'),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'lecture_id': lectureId,
        'title': title,
        'desc': description,
        'reviewed_at': '${reviewAt.year}-${reviewAt.month.toString().padLeft(2, '0')}-${reviewAt.day.toString().padLeft(2, '0')}',
        'lecture_title': lectureTitle,
        'subject_id': subjectId,
        'subject_name': subjectTitle,
        'created_at': createdAt?.toIso8601String(),
      };

  @override
  List<Object?> get props => [id, lectureId, title, description, reviewAt, lectureTitle, subjectId, subjectTitle, createdAt];
}
