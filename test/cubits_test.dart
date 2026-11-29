import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:med_team2/core/network/api_exception.dart';
import 'package:med_team2/core/state/resource_cubit.dart';
import 'package:med_team2/features/exams/data/exam_models.dart';
import 'package:med_team2/features/exams/data/exams_repository.dart';
import 'package:med_team2/features/exams/presentation/cubit/quiz_cubit.dart';
import 'package:mocktail/mocktail.dart';

class _MockExams extends Mock implements ExamsRepository {}

/// A cubit with a cached copy whose network call can be scripted.
class _FakeResource extends ResourceCubit<List<int>> {
  _FakeResource(this._cache, this._fetch);

  final List<int>? _cache;
  final Future<List<int>> Function() _fetch;

  @override
  List<int>? readCache() => _cache;

  @override
  Future<List<int>> fetch() => _fetch();
}

ExamDetails _exam() => const ExamDetails(
      id: 1,
      title: 'اختبار',
      subjectTitle: 'مادة',
      questions: [
        Question(id: 10, content: 'س1', choices: [
          Choice(id: 1, content: 'أ', isCorrect: true),
          Choice(id: 2, content: 'ب', isCorrect: false),
        ]),
        // An answer from a previous attempt must not leak into a new one.
        Question(id: 11, content: 'س2', selectedChoiceId: 3, choices: [
          Choice(id: 3, content: 'أ', isCorrect: false),
          Choice(id: 4, content: 'ب', isCorrect: true),
        ]),
      ],
    );

void main() {
  setUpAll(() => registerFallbackValue(0));

  group('ResourceCubit', () {
    blocTest<_FakeResource, ResourceState<List<int>>>(
      'shows the cache at once, then the fresh data',
      build: () => _FakeResource([1], () async => [1, 2]),
      act: (c) => c.load(),
      expect: () => [
        const ResourceState<List<int>>(status: LoadStatus.success, data: [1], refreshing: true),
        const ResourceState<List<int>>(status: LoadStatus.success, data: [1, 2]),
      ],
    );

    blocTest<_FakeResource, ResourceState<List<int>>>(
      'keeps the cache with a notice when offline',
      build: () => _FakeResource([1], () async => throw const ApiException('offline')),
      act: (c) => c.load(),
      expect: () => [
        const ResourceState<List<int>>(status: LoadStatus.success, data: [1], refreshing: true),
        const ResourceState<List<int>>(status: LoadStatus.success, data: [1], error: 'offline'),
      ],
    );

    blocTest<_FakeResource, ResourceState<List<int>>>(
      'offline with nothing cached keeps loading, never an error screen',
      build: () => _FakeResource(null, () async => throw const ApiException('offline')),
      act: (c) => c.load(),
      expect: () => [const ResourceState<List<int>>(status: LoadStatus.loading)],
    );

    blocTest<_FakeResource, ResourceState<List<int>>>(
      'a real server refusal with nothing cached is still a failure',
      build: () => _FakeResource(null, () async => throw const ApiException('refused', statusCode: 403)),
      act: (c) => c.load(),
      expect: () => [
        const ResourceState<List<int>>(status: LoadStatus.loading),
        const ResourceState<List<int>>(status: LoadStatus.failure, error: 'refused'),
      ],
    );
  });

  group('QuizCubit', () {
    late _MockExams repo;

    setUp(() {
      repo = _MockExams();
      when(() => repo.fetchExam(1)).thenAnswer((_) async => _exam());
      when(() => repo.submitAnswer(any(), any()))
          .thenAnswer((_) async => const AnswerResult(isCorrect: true, explanation: 'شرح'));
    });

    test('a new attempt starts clean, scores answers and reveals the explanation', () async {
      final cubit = QuizCubit(repo, 1);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.phase, QuizPhase.intro);
      expect(cubit.state.answeredCount, 0, reason: 'old answers are cleared');

      cubit.start();
      cubit.next();
      // Next is disabled until answered; the cubit ignores it, with no snackbar.
      expect(cubit.state.notice, isNull, reason: 'no snackbar');
      expect(cubit.state.index, 0, reason: 'cannot skip without answering');

      await cubit.choose(0);
      expect(cubit.state.current!.explanation, 'شرح');
      cubit.next();
      await cubit.choose(0); // wrong on the second question
      cubit.next();

      expect(cubit.state.phase, QuizPhase.result);
      expect(cubit.state.correctCount, 1);
      expect(cubit.state.scorePercent, 50);
      verify(() => repo.submitAnswer(10, 1)).called(1);
      verify(() => repo.submitAnswer(11, 3)).called(1);

      cubit.restart();
      expect(cubit.state.answeredCount, 0);
      await cubit.close();
    });

    test('favourite toggle rolls back when the server refuses', () async {
      when(() => repo.toggleFavorite(10)).thenThrow(const ApiException('خطأ'));
      final cubit = QuizCubit(repo, 1);
      await Future<void>.delayed(Duration.zero);
      cubit.start();

      await cubit.toggleFavorite();
      expect(cubit.state.current!.isFavorite, isFalse);
      expect(cubit.state.notice, 'خطأ');
      await cubit.close();
    });
  });
}
