import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';

/// Offline copies of API responses, in a box that belongs to one account.
///
/// Every account gets its own box; signing out deletes it. A second account
/// on the same phone therefore starts empty and can never see the first
/// account's subjects, answers, tasks or notes.
class UserCache {
  Box<String>? _box;
  String? _owner;

  static String _boxName(String owner) => 'cache_v2_$owner';

  Future<void> openFor(String owner) async {
    if (_owner == owner && _box?.isOpen == true) return;
    await _box?.close();
    _box = await Hive.openBox<String>(_boxName(owner));
    _owner = owner;
  }

  Future<void> deleteFor(String owner) async {
    if (_owner == owner) {
      await _box?.close();
      _box = null;
      _owner = null;
    }
    await Hive.deleteBoxFromDisk(_boxName(owner));
  }

  Object? read(String key) {
    final raw = _box?.get(key);
    if (raw == null) return null;
    try {
      return jsonDecode(raw);
    } catch (_) {
      return null;
    }
  }

  Future<void> write(String key, Object? json) async {
    final box = _box;
    if (box == null) return;
    await box.put(key, jsonEncode(json));
  }

  Future<void> remove(String key) async => _box?.delete(key);
}
