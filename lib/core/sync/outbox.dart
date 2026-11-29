import '../network/api_client.dart';
import '../network/api_exception.dart';
import '../storage/user_cache.dart';

/// How a new request treats one already waiting with the same key.
enum OutboxMerge {
  /// Last one wins (an exam answer changed before it was sent).
  replace,

  /// Two in a row undo each other (a toggle pressed twice offline).
  cancelPair,
}

class OutboxItem {
  const OutboxItem({required this.path, required this.key, this.body = const {}});

  final String path;
  final Map<String, dynamic> body;

  /// What the request is about ("task:7", "answer:12"), for merging.
  final String key;

  Map<String, dynamic> toJson() => {'path': path, 'key': key, 'body': body};

  static OutboxItem? fromJson(Object? json) {
    if (json is! Map) return null;
    final path = json['path'], key = json['key'], body = json['body'];
    if (path is! String || key is! String) return null;
    return OutboxItem(path: path, key: key, body: body is Map ? Map<String, dynamic>.from(body) : const {});
  }
}

/// Changes made without a connection (a task ticked, an answer, a favourite),
/// kept on the phone and sent in order when the connection returns: the
/// student never sees an error and the server ends up right.
///
/// Stored in the account's own cache, so signing out drops another account's
/// pending changes with the rest of its data.
class Outbox {
  Outbox(this._api, this._cache);

  final ApiClient _api;
  final UserCache _cache;

  static const _storageKey = 'outbox';
  bool _flushing = false;

  List<OutboxItem> _read() {
    final raw = _cache.read(_storageKey);
    if (raw is! List) return [];
    return raw.map(OutboxItem.fromJson).whereType<OutboxItem>().toList();
  }

  Future<void> _write(List<OutboxItem> items) => _cache.write(_storageKey, items.map((i) => i.toJson()).toList());

  bool get isEmpty => _read().isEmpty;

  /// Whether a change for [key] is still waiting to be sent.
  bool hasPending(String key) => _read().any((i) => i.key == key);

  Future<void> add(OutboxItem item, {OutboxMerge merge = OutboxMerge.replace}) async {
    final items = _read();
    final waiting = items.indexWhere((i) => i.key == item.key && i.path == item.path);
    if (waiting != -1 && merge == OutboxMerge.cancelPair) {
      items.removeAt(waiting);
    } else {
      if (waiting != -1) items.removeAt(waiting);
      items.add(item);
    }
    await _write(items);
  }

  /// Drops every waiting change about [key] (a task deleted offline makes its
  /// pending ticks pointless).
  Future<void> dropFor(String key) async => _write(_read().where((i) => i.key != key).toList());

  /// Sends what is waiting, oldest first. Stops at the first connection
  /// failure (to try again later); a change the server refuses is dropped,
  /// since sending it again would be refused again.
  Future<void> flush() async {
    if (_flushing) return;
    _flushing = true;
    try {
      while (true) {
        final items = _read();
        if (items.isEmpty) return;
        try {
          await _api.post(items.first.path, body: items.first.body);
        } on ApiException catch (e) {
          if (e.isNetwork) return;
        }
        // Remove the one just sent (matched, not by position: a merge may have
        // changed the list while it was on its way).
        final sent = items.first;
        final rest = _read();
        final at = rest.indexWhere((i) => i.key == sent.key && i.path == sent.path);
        if (at != -1) rest.removeAt(at);
        await _write(rest);
      }
    } finally {
      _flushing = false;
    }
  }
}
