import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/config/platform_features.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/storage/lecture_file_store.dart';
import '../../subjects/data/models/lecture.dart';

/// A lecture ready to be shown: a local file on mobile, raw bytes on web.
class LectureFile {
  const LectureFile({this.path, this.bytes});

  /// Local path of the PDF. Preferred: the viewer reads pages straight from
  /// disk instead of keeping the whole document in memory.
  final String? path;

  /// Only set on web, which has no file system.
  final Uint8List? bytes;

  bool get isEmpty => path == null && bytes == null;
}

/// Opens a lecture PDF: cached copy of the current version first, otherwise
/// download through the authenticated API (the server re-checks access),
/// otherwise any older cached copy when offline.
class LectureFileRepository {
  LectureFileRepository(this._api, this._store);

  final ApiClient _api;
  final LectureFileStore _store;

  Future<LectureFile> open({
    required int userId,
    required Lecture lecture,
    void Function(double progress)? onProgress,
    CancelToken? cancelToken,
  }) async {
    // Check before reading downloaded copies from an older app version too.
    if (PlatformFeatures.freeContentOnly && !lecture.isFree) {
      throw const ApiException('هذا المحتوى غير متاح في إصدار iOS');
    }
    final cachedPath = await _store.path(userId, lecture.id, lecture.version);
    if (cachedPath != null) return LectureFile(path: cachedPath);

    // Web keeps downloads in memory, so a cached copy has no path.
    final cachedBytes = await _store.read(userId, lecture.id, lecture.version);
    if (cachedBytes != null) return LectureFile(bytes: cachedBytes);

    try {
      final bytes = await _api.download(
        ApiEndpoints.lectureFile(lecture.id),
        cancelToken: cancelToken,
        onProgress: (received, total) {
          if (total > 0) onProgress?.call(received / total);
        },
      );
      if (bytes.length < 5 || String.fromCharCodes(bytes.sublist(0, 4)) != '%PDF') {
        throw const ApiException('الملف الذي وصل ليس ملف PDF صالحاً');
      }
      final path = await _store.write(userId, lecture.id, lecture.version, bytes);
      return path != null ? LectureFile(path: path) : LectureFile(bytes: bytes);
    } on ApiException catch (e) {
      if (e.isNetwork) {
        final olderPath = await _store.pathOfAnyVersion(userId, lecture.id);
        if (olderPath != null) return LectureFile(path: olderPath);
        final olderBytes = await _store.readAnyVersion(userId, lecture.id);
        if (olderBytes != null) return LectureFile(bytes: olderBytes);
        throw const ApiException(
          'المحاضرة غير محمّلة بعد. اتصل بالإنترنت مرة واحدة لتحميلها، وبعدها تفتح بدون إنترنت.',
        );
      }
      rethrow;
    }
  }
}
