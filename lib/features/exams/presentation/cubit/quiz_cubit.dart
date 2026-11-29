import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/lifecycle/connection_status.dart';
import '../../../../core/network/api_exception.dart';
import '../../data/exam_models.dart';
import '../../data/exams_repository.dart';

enum QuizPhase { loading, failure, intro, answering, result, review }

class QuizState extends Equatable {
  const QuizState({
    this.phase = QuizPhase.loading,
    this.exam,
    this.questions = const [],
    this.index = 0,
    this.error,
    this.notice,
  });

  final QuizPhase phase;
  final ExamDetails? exam;
  final List<Question> questions;
  final int index;
  final String? error;

  /// One-off message for a snackbar (e.g. "اختر إجابة أولاً").
  final String? notice;

  Question? get current => index >= 0 && index < questions.length ? questions[index] : null;
  bool get isFirst => index == 0;
  bool get isLast => index == questions.length - 1;
  int get correctCount => questions.where((q) => q.isAnsweredCorrectly).length;
  int get answeredCount => questions.where((q) => q.isAnswered).length;
  double get scorePercent => questions.isEmpty ? 0 : correctCount * 100 / questions.length;

  QuizState copyWith({
    QuizPhase? phase,
    ExamDetails? exam,
    List<Question>? questions,
    int? index,
    String? error,
    String? notice,
  }) =>
      QuizState(
        phase: phase ?? this.phase,
        exam: exam ?? this.exam,
        questions: questions ?? this.questions,
        index: index ?? this.index,
        error: error,
        notice: notice,
      );

  @override
  List<Object?> get props => [phase, exam, questions, index, error, notice];
}

/// One attempt at an exam: answers are revealed as they are picked and also
/// saved on the server; each attempt starts with a clean sheet.
class QuizCubit extends Cubit<QuizState> {
  QuizCubit(this._repository, this.examId) : super(const QuizState()) {
    ConnectionStatus.offline.addListener(_onConnection);
    load();
  }

  final ExamsRepository _repository;
  final int examId;

  /// Never opened before and no connection: keep loading and open it by
  /// itself when the connection returns (or on a quiet retry meanwhile).
  Timer? _retry;

  void _onConnection() {
    if (!ConnectionStatus.offline.value && _retry != null && !isClosed) load();
  }

  @override
  Future<void> close() {
    ConnectionStatus.offline.removeListener(_onConnection);
    _retry?.cancel();
    return super.close();
  }

  Future<void> load() async {
    _retry?.cancel();
    _retry = null;
    emit(const QuizState());
    try {
      final exam = await _repository.fetchExam(examId);
      if (isClosed) return;
      if (exam.questions.isEmpty) {
        emit(const QuizState(phase: QuizPhase.failure, error: 'لا توجد أسئلة في هذا الاختبار بعد'));
        return;
      }
      emit(QuizState(
        phase: QuizPhase.intro,
        exam: exam,
        questions: exam.questions.map((q) => q.copyWith(clearAnswer: true)).toList(),
      ));
    } on ApiException catch (e) {
      if (isClosed) return;
      if (e.isNetwork) {
        // Not an error: still loading, until the connection is back.
        _retry = Timer(const Duration(seconds: 15), load);
        return;
      }
      emit(QuizState(phase: QuizPhase.failure, error: e.message));
    }
  }

  void start() => emit(state.copyWith(phase: QuizPhase.answering, index: 0));

  Future<void> choose(int choiceIndex) async {
    final question = state.current;
    if (question == null || choiceIndex < 0 || choiceIndex >= question.choices.length) return;
    final choice = question.choices[choiceIndex];

    _replace(question.copyWith(selectedChoiceId: choice.id));

    try {
      // Null: offline, queued for later; the answer stands meanwhile.
      final result = await _repository.submitAnswer(question.id, choice.id);
      if (result?.explanation != null && !isClosed) {
        final latest = state.questions.firstWhere((q) => q.id == question.id, orElse: () => question);
        _replace(latest.copyWith(explanation: result!.explanation));
      }
    } on ApiException {
      // The attempt continues offline; the answer is simply not saved.
    }
  }

  void next() {
    // The button is disabled until then; no message needed.
    if (state.current?.isAnswered != true) return;
    if (state.isLast) {
      emit(state.copyWith(phase: QuizPhase.result));
    } else {
      emit(state.copyWith(index: state.index + 1));
    }
  }

  void previous() {
    if (!state.isFirst) emit(state.copyWith(index: state.index - 1));
  }

  void jumpTo(int index) {
    if (index >= 0 && index < state.questions.length) {
      emit(state.copyWith(index: index, phase: QuizPhase.answering));
    }
  }

  Future<void> toggleFavorite() async {
    final question = state.current;
    if (question == null) return;
    _replace(question.copyWith(isFavorite: !question.isFavorite));
    try {
      // Null: offline, queued; the heart keeps what was pressed.
      final isFavorite = await _repository.toggleFavorite(question.id);
      if (isFavorite == null) return;
      final latest = state.questions.firstWhere((q) => q.id == question.id, orElse: () => question);
      // The filled heart is the feedback; only failures get a message.
      _replace(latest.copyWith(isFavorite: isFavorite));
    } on ApiException catch (e) {
      _replace(question);
      emit(state.copyWith(notice: e.message));
    }
  }

  void showReview() => emit(state.copyWith(phase: QuizPhase.review));

  void restart() => emit(state.copyWith(
        phase: QuizPhase.answering,
        index: 0,
        questions: state.questions.map((q) => q.copyWith(clearAnswer: true)).toList(),
      ));

  void _replace(Question question) {
    if (isClosed) return;
    emit(state.copyWith(questions: [for (final q in state.questions) q.id == question.id ? question : q]));
  }
}
