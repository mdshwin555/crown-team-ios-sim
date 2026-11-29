import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/storage/user_cache.dart';
import '../../../core/utils/json_x.dart';
import 'volunteer_note.dart';

/// Volunteers' notes on archive lectures ("ملاحظات المتطوعين"). The last list
/// is kept on the device (as the server sent it) for offline viewing.
class VolunteerNotesRepository {
  VolunteerNotesRepository(this._api, this._cache);

  final ApiClient _api;
  final UserCache _cache;

  static const _key = 'my_lecture_notes';

  List<VolunteerNote>? cachedMine() {
    final raw = _cache.read(_key);
    if (raw is! List) return null;
    return raw.whereType<Map>().map((e) => VolunteerNote.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<List<VolunteerNote>> fetchMine() async {
    final response = await _api.get(ApiEndpoints.myLectureNotes);
    final raw = response.list('data');
    await _cache.write(_key, raw);
    return raw.map(VolunteerNote.fromJson).toList();
  }

  Future<VolunteerNote> add({
    required int lectureId,
    required int pageNumber,
    required NoteType type,
    required String body,
  }) async {
    final response = await _api.post(ApiEndpoints.lectureNotes(lectureId), body: {
      'page_number': pageNumber,
      'type': type.value,
      'body': body,
    });
    return VolunteerNote.fromJson(response.object('data'));
  }
}
