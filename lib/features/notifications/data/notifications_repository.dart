import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/storage/user_cache.dart';
import '../../../core/utils/json_x.dart';

/// A notification the administration sent from the dashboard.
class AppNotification extends Equatable {
  const AppNotification({required this.id, required this.title, required this.body, required this.isRead, this.sentAt});

  final int id;
  final String title;
  final String body;
  final bool isRead;
  final DateTime? sentAt;

  factory AppNotification.fromJson(Map<String, dynamic> json) => AppNotification(
        id: json.integer('id'),
        title: json.string('title'),
        body: json.string('body'),
        isRead: json.boolean('is_read'),
        sentAt: json.date('sent_at'),
      );

  @override
  List<Object?> get props => [id, title, body, isRead, sentAt];
}

/// The last list is kept on the device (as the server sent it), so the
/// screen shows it offline and refreshes quietly when the network is back.
class NotificationsRepository {
  NotificationsRepository(this._api, this._cache);

  final ApiClient _api;
  final UserCache _cache;

  static const _key = 'notifications';

  List<AppNotification>? cached() {
    final raw = _cache.read(_key);
    if (raw is! List) return null;
    return raw.whereType<Map>().map((e) => AppNotification.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  /// Unread notifications, for the bell on the home screen.
  final unread = ValueNotifier<int>(0);

  /// Newest first.
  Future<List<AppNotification>> fetch() async {
    final response = await _api.get(ApiEndpoints.notifications);
    unread.value = response.integer('unread');
    final raw = response.list('data');
    await _cache.write(_key, raw);
    return raw.map(AppNotification.fromJson).toList();
  }

  /// A single count, cheap enough to ask for whenever the home screen shows.
  Future<void> checkUnread() async {
    try {
      final response = await _api.get(ApiEndpoints.notificationsUnread);
      unread.value = response.integer('count');
    } on ApiException {
      // Keep the last known count.
    }
  }

  Future<void> markAllRead() async {
    unread.value = 0;
    try {
      await _api.post(ApiEndpoints.notificationsRead);
    } on ApiException {
      // Marked again the next time the list opens.
    }
  }
}
