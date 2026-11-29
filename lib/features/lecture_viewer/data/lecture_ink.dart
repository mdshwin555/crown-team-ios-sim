import 'dart:convert';
import 'dart:ui';

import 'package:hive_flutter/hive_flutter.dart';

/// One freehand stroke a student drew on a lecture page.
///
/// Points are stored as fractions of the page (0..1), not pixels, so a stroke
/// lands in the same spot whatever the zoom, the screen size or the
/// orientation. The width is a fraction of the page width for the same reason.
class InkStroke {
  const InkStroke({
    required this.page,
    required this.points,
    required this.color,
    required this.width,
    this.highlighter = false,
  });

  final int page;
  final List<Offset> points;
  final int color;
  final double width;

  /// A see-through marker drawn under the pen ink, not over the text.
  final bool highlighter;

  InkStroke copyWithPoint(Offset point) => InkStroke(
        page: page,
        points: [...points, point],
        color: color,
        width: width,
        highlighter: highlighter,
      );

  Map<String, dynamic> toJson() => {
        'p': page,
        'c': color,
        'w': width,
        if (highlighter) 'h': 1,
        // Flat list: half the JSON of a list of objects, and these can get long.
        'd': [for (final o in points) ...[o.dx, o.dy]],
      };

  static InkStroke? fromJson(Map<String, dynamic> json) {
    final flat = (json['d'] as List?)?.cast<num>() ?? const [];
    if (flat.length < 2) return null;

    final points = <Offset>[];
    for (var i = 0; i + 1 < flat.length; i += 2) {
      points.add(Offset(flat[i].toDouble(), flat[i + 1].toDouble()));
    }

    return InkStroke(
      page: (json['p'] as num?)?.toInt() ?? 1,
      points: points,
      color: (json['c'] as num?)?.toInt() ?? 0xFFE53935,
      width: (json['w'] as num?)?.toDouble() ?? 0.004,
      highlighter: json['h'] == 1,
    );
  }
}

/// The student's own drawings on lectures, on this device only.
///
/// Keyed by account and lecture, deliberately not by file version: a student
/// who annotated a lecture keeps those notes even after the admin re-uploads
/// the PDF.
class LectureInkStore {
  static const _boxName = 'lecture_ink';

  Future<Box<String>> _box() async =>
      Hive.isBoxOpen(_boxName) ? Hive.box<String>(_boxName) : await Hive.openBox<String>(_boxName);

  String _key(int userId, int lectureId) => '$userId/$lectureId';

  Future<List<InkStroke>> load(int userId, int lectureId) async {
    final raw = (await _box()).get(_key(userId, lectureId));
    if (raw == null || raw.isEmpty) return const [];

    try {
      final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      return [
        for (final json in list)
          ?InkStroke.fromJson(json),
      ];
    } catch (_) {
      // Corrupt entry: better an empty page than a screen that will not open.
      return const [];
    }
  }

  Future<void> save(int userId, int lectureId, List<InkStroke> strokes) async {
    final box = await _box();
    final key = _key(userId, lectureId);

    if (strokes.isEmpty) {
      await box.delete(key);
      return;
    }
    await box.put(key, jsonEncode([for (final s in strokes) s.toJson()]));
  }

  /// Called when an account signs out of this device.
  Future<void> deleteForUser(int userId) async {
    final box = await _box();
    await box.deleteAll(box.keys.where((k) => k.toString().startsWith('$userId/')).toList());
  }
}
