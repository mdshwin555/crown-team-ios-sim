import 'package:equatable/equatable.dart';

import '../../../core/utils/json_x.dart';

class Choice extends Equatable {
  const Choice({required this.id, required this.content, required this.isCorrect});

  final int id;
  final String content;
  final bool isCorrect;

  factory Choice.fromJson(Map<String, dynamic> json) =>
      Choice(id: json.integer('id'), content: json.string('content'), isCorrect: json.boolean('is_correct'));

  Map<String, dynamic> toJson() => {'id': id, 'content': content, 'is_correct': isCorrect};

  @override
  List<Object?> get props => [id, content, isCorrect];
}

class Question extends Equatable {
  const Question({
    required this.id,
    required this.content,
    required this.choices,
    this.explanation,
    this.selectedChoiceId,
    this.isFavorite = false,
    this.examTitle,
    this.subjectTitle,
  });

  final int id;
  final String content;
  final List<Choice> choices;
  final String? explanation;
  final int? selectedChoiceId;
  final bool isFavorite;

  /// Only filled for favourites (which come from several exams).
  final String? examTitle;
  final String? subjectTitle;

  bool get isAnswered => selectedChoiceId != null;

  Choice? get correctChoice {
    for (final c in choices) {
      if (c.isCorrect) return c;
    }
    return null;
  }

  bool get isAnsweredCorrectly => isAnswered && correctChoice?.id == selectedChoiceId;

  factory Question.fromJson(Map<String, dynamic> json) => Question(
        id: json.integer('id'),
        content: json.string('content'),
        choices: json.list('choices').map(Choice.fromJson).toList(),
        explanation: json.stringOrNull('explanation'),
        selectedChoiceId: json.object('user_answer').integerOrNull('selected_choice_id'),
        isFavorite: json.boolean('is_favorite'),
        examTitle: json.object('exam').stringOrNull('title'),
        subjectTitle: json.object('subject').stringOrNull('title'),
      );

  Question copyWith({int? selectedChoiceId, bool clearAnswer = false, bool? isFavorite, String? explanation}) =>
      Question(
        id: id,
        content: content,
        choices: choices,
        explanation: explanation ?? this.explanation,
        selectedChoiceId: clearAnswer ? null : (selectedChoiceId ?? this.selectedChoiceId),
        isFavorite: isFavorite ?? this.isFavorite,
        examTitle: examTitle,
        subjectTitle: subjectTitle,
      );

  @override
  List<Object?> get props => [id, content, choices, explanation, selectedChoiceId, isFavorite, examTitle, subjectTitle];
}

class ExamDetails extends Equatable {
  const ExamDetails({
    required this.id,
    required this.title,
    required this.subjectTitle,
    required this.questions,
    this.description,
    this.answeredBefore = 0,
    this.correctBefore = 0,
  });

  final int id;
  final String title;
  final String subjectTitle;
  final List<Question> questions;
  final String? description;

  /// The student's earlier attempt, from `statistics` (0 when never tried).
  final int answeredBefore;
  final int correctBefore;

  factory ExamDetails.fromJson(Map<String, dynamic> json) {
    final stats = json.object('statistics');
    return ExamDetails(
      id: json.integer('id'),
      title: json.string('title'),
      subjectTitle: json.object('subject').string('title'),
      questions: json.list('questions').map(Question.fromJson).toList(),
      description: json.stringOrNull('description'),
      answeredBefore: stats.integer('answered_questions'),
      correctBefore: stats.integer('correct_answers'),
    );
  }

  @override
  List<Object?> get props => [id, title, subjectTitle, questions, description, answeredBefore, correctBefore];
}
