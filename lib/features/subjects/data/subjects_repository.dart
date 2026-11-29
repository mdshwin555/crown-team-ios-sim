import '../../../core/config/platform_features.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/storage/user_cache.dart';
import '../../../core/utils/json_x.dart';
import 'models/lecture.dart';
import 'models/subject.dart';
import 'models/subject_details.dart';

/// Subjects, their details and the volunteer archive. Every network answer
/// is also written to the signed-in account's cache, so screens can show
/// the last known data instantly and offline.
class SubjectsRepository {
  SubjectsRepository(this._api, this._cache);

  final ApiClient _api;
  final UserCache _cache;

  static const _subjectsKey = 'subjects';
  static const _archiveKey = 'archive';
  static String _detailsKey(int id) => 'subject_$id';

  List<Subject>? cachedSubjects() {
    final raw = _cache.read(_subjectsKey);
    if (raw is! List) return null;
    return raw.whereType<Map>().map((e) => Subject.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<List<Subject>> fetchSubjects() async {
    final response = await _api.get(ApiEndpoints.subjects);
    final subjects = response.list('data').map(Subject.fromJson).toList();
    await _cache.write(_subjectsKey, subjects.map((s) => s.toJson()).toList());
    return subjects;
  }

  SubjectDetails? cachedDetails(int subjectId) {
    final raw = _cache.read(_detailsKey(subjectId));
    if (raw is! Map) return null;
    return SubjectDetails.fromJson(Map<String, dynamic>.from(raw));
  }

  Future<SubjectDetails> fetchDetails(int subjectId) async {
    final response = await _api.get(ApiEndpoints.subject(subjectId));
    final details = SubjectDetails.fromJson(response.object('data'));
    await _cache.write(_detailsKey(subjectId), details.toJson());
    return details;
  }

  /// Redeems a subscription code. Any valid code unlocks any subject.
  Future<String> subscribe(int subjectId, String code) async {
    if (!PlatformFeatures.courseActivation) {
      throw const ApiException('تفعيل المواد غير متاح على iOS');
    }
    final response = await _api.post(ApiEndpoints.subscribe(subjectId), body: {'code': code.trim().toUpperCase()});
    return response.string('message', fallback: 'تم الاشتراك بنجاح');
  }

  List<ArchiveSubject>? cachedArchive() {
    final raw = _cache.read(_archiveKey);
    if (raw is! List) return null;
    return raw.whereType<Map>().map((e) => ArchiveSubject.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<List<ArchiveSubject>> fetchArchive() async {
    final response = await _api.get(ApiEndpoints.archive);
    final archive = response.list('data').map(ArchiveSubject.fromJson).toList();
    await _cache.write(_archiveKey, archive.map((a) => a.toJson()).toList());
    return archive;
  }

  Future<bool> inAppPaymentEnabled() async {
    if (!PlatformFeatures.courseActivation) return false;
    final response = await _api.get(ApiEndpoints.paymentStatus);
    return response.boolean('in_app_payment_enabled');
  }
}

/// A subject the student volunteers in, with its archive lectures.
class ArchiveSubject {
  const ArchiveSubject({required this.id, required this.title, this.image, this.lectures = const []});

  final int id;
  final String title;
  final String? image;
  final List<Lecture> lectures;

  factory ArchiveSubject.fromJson(Map<String, dynamic> json) {
    final id = json.integer('id');
    return ArchiveSubject(
      id: id,
      title: json.string('title'),
      image: json.stringOrNull('image'),
      lectures: json
          .list('lectures')
          .map((e) => Lecture.fromJson(e, subjectId: id))
          .where((lecture) => !PlatformFeatures.freeContentOnly || lecture.isFree)
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'image': image,
    'lectures': lectures.map((l) => l.toJson()).toList(),
  };
}
