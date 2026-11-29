import 'package:equatable/equatable.dart';

import '../../../core/lifecycle/connection_status.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/storage/user_cache.dart';
import '../../../core/sync/outbox.dart';
import '../../../core/utils/json_x.dart';

class ChatMessage extends Equatable {
  const ChatMessage({
    required this.id,
    required this.content,
    required this.isMine,
    required this.timeLabel,
    this.sentAt,
    this.pending = false,
  });

  final int id;
  final String content;
  final bool isMine;

  /// Written offline and not sent yet (a negative local id); shows a clock.
  final bool pending;

  /// The server's ready-made text (English "5 seconds ago"); only shown when
  /// an older server sends no [sentAt].
  final String timeLabel;

  final DateTime? sentAt;

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        id: json.integer('id'),
        content: json.string('content'),
        isMine: json.boolean('is_mine'),
        timeLabel: json.string('created_at'),
        sentAt: json.date('sent_at') ?? _fromRelative(json.string('created_at')),
        pending: json.boolean('pending'),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'content': content,
        'is_mine': isMine,
        'created_at': timeLabel,
        'sent_at': sentAt?.toIso8601String(),
        'pending': pending,
      };

  static final _relative = RegExp(r'^(\d+|an?)\s+(second|minute|hour|day|week|month|year)s?\s+(ago|before)$');

  /// Servers without sent_at only send English like "5 minutes ago"; turn it
  /// back into a clock time (exact to the unit it was given in) so the chat
  /// never shows English text.
  static DateTime? _fromRelative(String text) {
    final value = text.trim().toLowerCase();
    if (value == 'just now') return DateTime.now();
    final match = _relative.firstMatch(value);
    if (match == null) return null;
    final amount = int.tryParse(match[1]!) ?? 1;
    final unit = switch (match[2]) {
      'second' => const Duration(seconds: 1),
      'minute' => const Duration(minutes: 1),
      'hour' => const Duration(hours: 1),
      'day' => const Duration(days: 1),
      'week' => const Duration(days: 7),
      'month' => const Duration(days: 30),
      _ => const Duration(days: 365),
    };
    return DateTime.now().subtract(unit * amount);
  }

  @override
  List<Object?> get props => [id, content, isMine, timeLabel, sentAt, pending];
}

/// Messages between the student and the administration, kept on the phone:
/// the thread opens offline, and a message written offline waits in the
/// [Outbox] (shown with a clock) until it can be sent.
class ChatRepository {
  ChatRepository(this._api, this._cache, this._outbox);

  final ApiClient _api;
  final UserCache _cache;
  final Outbox _outbox;

  static const _messagesKey = 'chat_messages';
  static const _pendingKey = 'chat_pending';

  static List<ChatMessage> _decode(Object? raw) =>
      raw is List ? raw.whereType<Map>().map((m) => ChatMessage.fromJson(Map<String, dynamic>.from(m))).toList() : [];

  /// The thread as last seen, or null if never opened.
  List<ChatMessage>? cached() {
    final raw = _cache.read(_messagesKey);
    return raw == null ? null : _decode(raw);
  }

  /// Oldest first, ready for a bottom-anchored list. With [afterId], only the
  /// messages newer than it (servers without that filter return them all).
  Future<List<ChatMessage>> fetch({int? afterId}) async {
    final response = await _api.get(ApiEndpoints.messages, query: afterId == null ? null : {'after_id': afterId});
    final messages = response.list('data').map(ChatMessage.fromJson).toList().reversed.toList();
    if (afterId == null) {
      await _cache.write(_messagesKey, messages.map((m) => m.toJson()).toList());
    } else if (messages.isNotEmpty) {
      final known = cached() ?? [];
      final ids = known.map((m) => m.id).toSet();
      await _cache.write(
        _messagesKey,
        [...known, ...messages.where((m) => !ids.contains(m.id))].map((m) => m.toJson()).toList(),
      );
    }
    return messages;
  }

  /// Sent now, or kept as a pending message (null error) when offline.
  Future<ChatMessage> send(String content) async {
    // Known to be offline: no point waiting for the request to time out.
    if (ConnectionStatus.offline.value) return _queue(content);
    try {
      final response = await _api.post(ApiEndpoints.sendMessage, body: {'content': content});
      return ChatMessage.fromJson(response.object('data'));
    } on ApiException catch (e) {
      if (!e.isNetwork) rethrow;
      return _queue(content);
    }
  }

  Future<ChatMessage> _queue(String content) async {
    final message = ChatMessage(
      id: -DateTime.now().millisecondsSinceEpoch,
      content: content,
      isMine: true,
      timeLabel: '',
      sentAt: DateTime.now(),
      pending: true,
    );
    await _outbox
        .add(OutboxItem(path: ApiEndpoints.sendMessage, key: 'chat:${message.id}', body: {'content': content}));
    await _cache.write(_pendingKey, [...pending(), message].map((m) => m.toJson()).toList());
    return message;
  }

  /// Messages still waiting to be sent; the ones the outbox has already sent
  /// are forgotten here (the server's thread has them now).
  List<ChatMessage> pending() =>
      _decode(_cache.read(_pendingKey)).where((m) => _outbox.hasPending('chat:${m.id}')).toList();

  /// Sends what is waiting (if the connection allows) and tidies the list.
  Future<void> sendPending() async {
    await _outbox.flush();
    await _cache.write(_pendingKey, pending().map((m) => m.toJson()).toList());
  }
}
