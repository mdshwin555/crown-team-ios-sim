import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/network/api_exception.dart';
import 'chat_repository.dart';

/// Unread admin replies, for the badge on "تواصل مع الإدارة".
///
/// Messages have no read flag on the server, so the device remembers the
/// newest message id the student has seen (per account); everything from the
/// administration after it counts as unread. Checking asks the server only for
/// messages after that id, which is usually an empty list.
class ChatUnread {
  ChatUnread(this._repository, this._prefs);

  final ChatRepository _repository;
  final SharedPreferences _prefs;

  final count = ValueNotifier<int>(0);

  bool _checking = false;

  String _key(int userId) => 'chat_last_seen_$userId';

  Future<void> check(int userId) async {
    if (_checking) return;
    _checking = true;
    try {
      final lastSeen = _prefs.getInt(_key(userId));
      if (lastSeen == null) {
        // First run on this device: replies after the student's own last
        // message are the ones they have not answered, so not seen either.
        final all = await _repository.fetch();
        final lastMine = all.lastIndexWhere((m) => m.isMine);
        count.value = all.skip(lastMine + 1).where((m) => !m.isMine).length;
        final seenUpTo = lastMine >= 0 ? all[lastMine].id : 0;
        await _prefs.setInt(_key(userId), seenUpTo);
        return;
      }
      final newer = await _repository.fetch(afterId: lastSeen);
      count.value = newer.where((m) => !m.isMine).length;
    } on ApiException {
      // Keep the last known count; the next check will try again.
    } finally {
      _checking = false;
    }
  }

  /// The chat screen showed everything up to [messageId].
  Future<void> markSeen(int userId, int messageId) async {
    count.value = 0;
    if (messageId > (_prefs.getInt(_key(userId)) ?? 0)) {
      await _prefs.setInt(_key(userId), messageId);
    }
  }
}
