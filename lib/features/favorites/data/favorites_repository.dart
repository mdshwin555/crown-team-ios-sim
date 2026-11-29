import '../../../core/network/api_client.dart';
import '../../../core/config/platform_features.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/storage/user_cache.dart';
import '../../../core/sync/outbox.dart';
import '../../../core/utils/json_x.dart';
import '../../exams/data/exam_models.dart';

class FavoritesRepository {
  FavoritesRepository(this._api, this._cache, this._outbox);

  final ApiClient _api;
  final UserCache _cache;
  final Outbox _outbox;

  static const _key = 'favorites';

  List<Question>? cached() {
    final raw = _cache.read(_key);
    if (raw is! List) return null;
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .where(_availableOnPlatform)
        .map(_fromItem)
        .toList();
  }

  Future<List<Question>> fetch() async {
    final response = await _api.get(ApiEndpoints.favoriteQuestions);
    final items = response.list('data');
    await _cache.write(_key, items);
    return items.where(_availableOnPlatform).map(_fromItem).toList();
  }

  bool _availableOnPlatform(Map<String, dynamic> item) {
    if (!PlatformFeatures.freeContentOnly) return true;
    final exam = item.object('question').object('exam');
    if (exam.boolean('is_free')) return true;
    final id = exam.integerOrNull('id');
    if (id == null) return false;
    final cachedExam = _cache.read('exam_$id');
    return cachedExam is Map && cachedExam['is_free'] == true;
  }

  Future<bool> toggle(int questionId) async {
    final response = await _api.post(ApiEndpoints.toggleFavorite(questionId));
    return response.object('data').boolean('is_favorited');
  }

  /// Removed without a connection: gone from the local copy now, the toggle
  /// sent when the connection returns.
  Future<void> removeOffline(int questionId) async {
    await _outbox.add(
      OutboxItem(path: ApiEndpoints.toggleFavorite(questionId), key: 'favorite:$questionId'),
      merge: OutboxMerge.cancelPair,
    );
    final raw = _cache.read(_key);
    if (raw is List) {
      await _cache.write(
        _key,
        raw.where((item) => !(item is Map && item['question'] is Map && item['question']['id'] == questionId)).toList(),
      );
    }
  }

  /// Favourite items wrap the question: {id, question: {...}, note, added_at}.
  Question _fromItem(Map<String, dynamic> item) =>
      Question.fromJson(item.object('question')).copyWith(isFavorite: true);
}
