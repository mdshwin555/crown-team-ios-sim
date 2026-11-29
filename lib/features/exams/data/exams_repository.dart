import '../../../core/network/api_client.dart';
import '../../../core/config/platform_features.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/storage/user_cache.dart';
import '../../../core/sync/outbox.dart';
import '../../../core/utils/json_x.dart';
import 'exam_models.dart';

class AnswerResult {
  const AnswerResult({required this.isCorrect, this.explanation});

  final bool isCorrect;
  final String? explanation;
}

/// Exams work offline: each opened exam is kept on the phone, and answers or
/// favourites given without a connection wait in the [Outbox].
class ExamsRepository {
  ExamsRepository(this._api, this._cache, this._outbox);

  final ApiClient _api;
  final UserCache _cache;
  final Outbox _outbox;

  static String _key(int examId) => 'exam_$examId';

  /// The exam from the server, or its local copy when offline.
  Future<ExamDetails> fetchExam(int examId) async {
    try {
      final response = await _api.get(ApiEndpoints.exam(examId));
      final data = response.object('data');
      _checkFreeContent(data);
      await _cache.write(_key(examId), data);
      return ExamDetails.fromJson(data);
    } on ApiException catch (e) {
      final cached = _cache.read(_key(examId));
      if (e.isNetwork && cached is Map) {
        final data = Map<String, dynamic>.from(cached);
        _checkFreeContent(data);
        return ExamDetails.fromJson(data);
      }
      rethrow;
    }
  }

  void _checkFreeContent(Map<String, dynamic> data) {
    if (PlatformFeatures.freeContentOnly && !data.boolean('is_free')) {
      throw const ApiException('هذا الاختبار غير متاح في إصدار iOS', statusCode: 403);
    }
  }

  /// Null when offline: the answer is queued and sent later.
  Future<AnswerResult?> submitAnswer(int questionId, int choiceId) async {
    final path = ApiEndpoints.answerQuestion(questionId);
    final body = {'selected_choice_id': choiceId};
    try {
      final response = await _api.post(path, body: body);
      final data = response.object('data');
      return AnswerResult(isCorrect: data.boolean('is_correct'), explanation: data.stringOrNull('explanation'));
    } on ApiException catch (e) {
      if (!e.isNetwork) rethrow;
      await _outbox.add(OutboxItem(path: path, key: 'answer:$questionId', body: body));
      return null;
    }
  }

  /// The new favourite state, or null when offline (queued; the heart keeps
  /// what the student pressed).
  Future<bool?> toggleFavorite(int questionId) async {
    final path = ApiEndpoints.toggleFavorite(questionId);
    try {
      final response = await _api.post(path);
      return response.object('data').boolean('is_favorited');
    } on ApiException catch (e) {
      if (!e.isNetwork) rethrow;
      await _outbox.add(
        OutboxItem(path: path, key: 'favorite:$questionId'),
        merge: OutboxMerge.cancelPair,
      );
      return null;
    }
  }
}
