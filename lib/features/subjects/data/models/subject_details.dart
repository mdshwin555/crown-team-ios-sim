import 'package:equatable/equatable.dart';

import '../../../../core/utils/json_x.dart';
import '../../../../core/config/platform_features.dart';
import 'lecture.dart';
import 'subject.dart';

class ExamSummary extends Equatable {
  const ExamSummary({
    required this.id,
    required this.title,
    this.description,
    this.questionsCount = 0,
    this.canAccess = false,
    this.isFree = false,
  });

  final int id;
  final String title;
  final String? description;
  final int questionsCount;
  final bool canAccess;
  final bool isFree;

  factory ExamSummary.fromJson(Map<String, dynamic> json) => ExamSummary(
    id: json.integer('id'),
    title: json.string('title'),
    description: json.stringOrNull('description'),
    questionsCount: json.integer(
      'questions_count',
      fallbackKey: 'total_questions',
    ),
    canAccess:
        json.boolean('can_access') &&
        (!PlatformFeatures.freeContentOnly || json.boolean('is_free')),
    isFree: json.boolean('is_free'),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'questions_count': questionsCount,
    'can_access': canAccess,
    'is_free': isFree,
  };

  @override
  List<Object?> get props => [
    id,
    title,
    description,
    questionsCount,
    canAccess,
    isFree,
  ];
}

class SubjectDetails extends Equatable {
  const SubjectDetails({
    required this.subject,
    required this.isSubscribed,
    required this.description,
    required this.professors,
    required this.lectures,
    required this.exams,
    this.totalPages = 0,
  });

  final Subject subject;
  final bool isSubscribed;
  final String description;
  final List<Professor> professors;
  final List<Lecture> lectures;
  final List<ExamSummary> exams;
  final int totalPages;

  factory SubjectDetails.fromJson(Map<String, dynamic> json) {
    final subject = Subject.fromJson(json.object('subject'));
    final sections = json.object('sections');
    final about = sections.object('about');
    final professors = about
        .list('professors')
        .map(Professor.fromJson)
        .toList();
    final lectures = sections
        .list('lectures')
        .map((e) => Lecture.fromJson(e, subjectId: subject.id))
        .where((lecture) => !PlatformFeatures.freeContentOnly || lecture.isFree)
        .toList();

    return SubjectDetails(
      subject: subject,
      isSubscribed:
          !PlatformFeatures.freeContentOnly && json.boolean('is_subscribed'),
      description:
          about.stringOrNull('description') ?? subject.description ?? '',
      professors: professors.isNotEmpty ? professors : subject.professors,
      lectures: lectures,
      exams: sections
          .list('exams')
          .map(ExamSummary.fromJson)
          .where((exam) => !PlatformFeatures.freeContentOnly || exam.isFree)
          .toList(),
      totalPages: PlatformFeatures.freeContentOnly
          ? lectures.fold(0, (total, lecture) => total + lecture.pageCount)
          : json.object('statistics').integer('total_pages'),
    );
  }

  Map<String, dynamic> toJson() => {
    'subject': subject.toJson(),
    'is_subscribed': isSubscribed,
    'statistics': {'total_pages': totalPages},
    'sections': {
      'about': {
        'description': description,
        'professors': professors.map((p) => p.toJson()).toList(),
      },
      'lectures': lectures.map((l) => l.toJson()).toList(),
      'exams': exams.map((e) => e.toJson()).toList(),
    },
  };

  @override
  List<Object?> get props => [
    subject,
    isSubscribed,
    description,
    professors,
    lectures,
    exams,
    totalPages,
  ];
}
