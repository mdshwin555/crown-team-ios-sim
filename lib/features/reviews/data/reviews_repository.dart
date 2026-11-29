import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/storage/user_cache.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/json_x.dart';
import 'review_sheet.dart';

class ReviewsRepository {
  ReviewsRepository(this._api, this._cache);

  final ApiClient _api;
  final UserCache _cache;

  static const _key = 'review_sheets';

  List<ReviewSheet>? cached() {
    final raw = _cache.read(_key);
    if (raw is! List) return null;
    return raw.whereType<Map>().map((e) => ReviewSheet.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<List<ReviewSheet>> fetchAll() async {
    final response = await _api.get(ApiEndpoints.reviews);
    final sheets = response.list('data').map(ReviewSheet.fromJson).toList()
      ..sort((a, b) => a.reviewAt.compareTo(b.reviewAt));
    await _cache.write(_key, sheets.map((s) => s.toJson()).toList());
    return sheets;
  }

  Future<ReviewSheet> create({
    required int lectureId,
    required String title,
    String? description,
    required DateTime reviewAt,
  }) async {
    final response = await _api.post(ApiEndpoints.storeReview, body: {
      'lecture_id': lectureId,
      'title': title,
      'desc': description,
      'reviewed_at': Formatters.apiDate(reviewAt),
    });
    return ReviewSheet.fromJson(response.object('data'));
  }

  /// Moves the next review date (used by the "صعب / متوسط / سهل" evaluation
  /// and by editing). Kept on the server, so it survives reinstalling.
  Future<ReviewSheet> update(int id, {String? title, String? description, DateTime? reviewAt}) async {
    final response = await _api.post(ApiEndpoints.updateReview(id), body: {
      'title': ?title,
      'desc': ?description,
      if (reviewAt != null) 'reviewed_at': Formatters.apiDate(reviewAt),
    });
    return ReviewSheet.fromJson(response.object('data'));
  }

  Future<void> delete(int id) => _api.post(ApiEndpoints.deleteReview(id));
}
