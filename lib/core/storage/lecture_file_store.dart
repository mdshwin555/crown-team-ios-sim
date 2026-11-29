import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Downloaded lecture PDFs, kept so a lecture opens offline after the first
/// download. Files live in the app's private support directory, in a folder
/// per account that is deleted on sign-out.
///
/// A file is named after the lecture id and its server version, so a lecture
/// the admin re-uploads is downloaded again automatically.
///
/// The viewer reads lectures by *path*, not by bytes: PDFium then pages the
/// file in from disk instead of us holding a 30 MB document in the Dart heap.
/// The byte methods remain for the web build, which has no file system.
class LectureFileStore {
  final Map<String, Uint8List> _memory = {};

  Future<Directory?> _dir(int userId) async {
    if (kIsWeb) return null;
    final base = await getApplicationSupportDirectory();
    final dir = Directory('${base.path}/lectures/$userId');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir;
  }

  String _name(int lectureId, String version) =>
      '${lectureId}_${version.replaceAll(RegExp(r'[^0-9A-Za-z]'), '')}.pdf';

  /// Path of the cached current version, or null when it is not on disk.
  Future<String?> path(int userId, int lectureId, String version) async {
    final dir = await _dir(userId);
    if (dir == null) return null;
    final file = File('${dir.path}/${_name(lectureId, version)}');
    return file.existsSync() && file.lengthSync() > 0 ? file.path : null;
  }

  /// Path of any cached copy, even an older version (offline fallback).
  Future<String?> pathOfAnyVersion(int userId, int lectureId) async {
    final file = await _anyVersionFile(userId, lectureId);
    return file?.path;
  }

  Future<Uint8List?> read(int userId, int lectureId, String version) async {
    final key = '$userId/${_name(lectureId, version)}';
    if (_memory.containsKey(key)) return _memory[key];

    final path = await this.path(userId, lectureId, version);
    return path == null ? null : File(path).readAsBytes();
  }

  /// Any cached copy of the lecture, even an older version (offline fallback).
  Future<Uint8List?> readAnyVersion(int userId, int lectureId) async {
    final dir = await _dir(userId);
    if (dir == null) {
      final match = _memory.entries.where((e) => e.key.startsWith('$userId/${lectureId}_'));
      return match.isEmpty ? null : match.first.value;
    }
    final file = await _anyVersionFile(userId, lectureId);
    return file?.readAsBytes();
  }

  Future<File?> _anyVersionFile(int userId, int lectureId) async {
    final dir = await _dir(userId);
    if (dir == null) return null;
    final files = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.uri.pathSegments.last.startsWith('${lectureId}_'))
        .toList();
    if (files.isEmpty) return null;
    files.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
    return files.first;
  }

  /// Stores the download and returns its path (null on web, where it is kept
  /// in memory instead).
  Future<String?> write(int userId, int lectureId, String version, Uint8List bytes) async {
    final dir = await _dir(userId);
    if (dir == null) {
      _memory['$userId/${_name(lectureId, version)}'] = bytes;
      return null;
    }

    // Drop older versions of the same lecture.
    for (final f in dir.listSync().whereType<File>()) {
      if (f.uri.pathSegments.last.startsWith('${lectureId}_')) f.deleteSync();
    }
    final file = File('${dir.path}/${_name(lectureId, version)}');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  Future<void> deleteForUser(int userId) async {
    _memory.removeWhere((key, _) => key.startsWith('$userId/'));
    final dir = await _dir(userId);
    if (dir != null && dir.existsSync()) await dir.delete(recursive: true);
  }
}
