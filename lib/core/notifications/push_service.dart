import 'dart:async';
import 'dart:ui' show Color;
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:go_router/go_router.dart';

import '../../features/chat/data/chat_presence.dart';
import '../../features/chat/data/chat_unread.dart';
import '../../features/notifications/data/notifications_repository.dart';
import '../network/api_client.dart';
import '../network/api_endpoints.dart';
import '../routing/routes.dart';
import '../session/session_cubit.dart';
import '../session/session_state.dart';
import 'reminder_service.dart';
import 'task_alarm.dart';

/// Background messages need a top-level handler; the system already shows
/// the notification from the FCM payload, so there is nothing to do here.
@pragma('vm:entry-point')
Future<void> _onBackgroundMessage(RemoteMessage message) async {}

/// Notifications from the administration: chat replies ("رد من الإدارة")
/// and announcements sent from the dashboard's "الإشعارات".
///
///  * App closed or in the background: Firebase shows the notification.
///  * App open: a local notification; for a chat reply the home badge updates too.
///  * App open on the chat: a reply shows no banner, the thread just fetches it.
///
/// Tapping a chat reply opens the chat; an announcement opens the notifications list. The device token is sent to the
/// server after sign-in and removed before sign-out.
class PushService {
  PushService({
    required this._api,
    required this._session,
    required this._unread,
    required this._notifications,
  });

  final ApiClient _api;
  final SessionCubit _session;
  final ChatUnread _unread;
  final NotificationsRepository _notifications;
  final _local = FlutterLocalNotificationsPlugin();

  GoRouter? _router;
  bool _enabled = false;
  String? _openWhenSignedIn;
  String? _registeredToken;
  bool _registering = false;

  static const _channel = AndroidNotificationChannel(
    'admin_messages',
    'رسائل الإدارة',
    description: 'ردود الإدارة على محادثتك',
    importance: Importance.high,
  );

  Future<void> init(GoRouter router) async {
    _router = router;
    if (kIsWeb) return;
    try {
      await Firebase.initializeApp();
    } catch (e) {
      // No Firebase config for this platform (iOS needs GoogleService-Info.plist).
      debugPrint('Push disabled: $e');
      return;
    }
    _enabled = true;

    FirebaseMessaging.onBackgroundMessage(_onBackgroundMessage);
    await _local.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_stat_logo'),
        iOS: DarwinInitializationSettings(),
      ),
      onDidReceiveNotificationResponse: (response) {
        if (response.payload == 'chat') _open(Routes.chat);
        if (response.payload == 'notifications') _open(Routes.notifications);
        // Task alarms: their buttons, or a tap that opens the tasks.
        if (TaskAlarm.read(response.payload) != null) {
          response.actionId == null
              ? _open(Routes.tasks)
              : ReminderService.handleForegroundResponse(response);
        }
      },
      // Same plugin as ReminderService: re-initializing must keep its handler.
      onDidReceiveBackgroundNotificationResponse: taskAlarmBackgroundAction,
    );
    await _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);

    FirebaseMessaging.onMessage.listen(_onForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen(_openFor);
    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) _openFor(initial);

    FirebaseMessaging.instance.onRegistered.listen((token) => _register(token));
    _session.stream.listen(_onSession);
    _session.addSignOutHook(_unregister);
    _onSession(_session.state);
  }

  bool _isAdminMessage(RemoteMessage message) =>
      message.data['type'] == 'admin_message';

  void _openFor(RemoteMessage message) {
    if (_isAdminMessage(message)) _open(Routes.chat);
    if (message.data['type'] == 'broadcast') _open(Routes.notifications);
  }

  Future<void> _onSession(SessionState state) async {
    if (!state.isAuthenticated) {
      _registeredToken = null;
      return;
    }
    final pending = _openWhenSignedIn;
    if (pending != null) {
      _openWhenSignedIn = null;
      _router?.push(pending);
    }
    // Sign-in emits the session twice (sign-in, then the fresh profile): register once.
    if (_registeredToken != null || _registering) return;
    _registering = true;
    try {
      await FirebaseMessaging.instance.requestPermission();
      await FirebaseMessaging.instance.register();
    } catch (e) {
      debugPrint('Push token unavailable: $e');
    } finally {
      _registering = false;
    }
  }

  Future<void> _register(String token) async {
    if (!_enabled || !_session.state.isAuthenticated) return;
    try {
      await _api.post(
        ApiEndpoints.pushToken,
        body: {'token': token, 'platform': Platform.isIOS ? 'ios' : 'android'},
      );
      _registeredToken = token;
    } catch (_) {
      // Tried again on the next sign-in or token refresh.
    }
  }

  Future<void> _unregister() async {
    final token = _registeredToken;
    if (!_enabled || token == null) return;
    await _api.post(ApiEndpoints.pushTokenRemove, body: {'token': token});
    _registeredToken = null;
  }

  Future<void> _onForegroundMessage(RemoteMessage message) async {
    final isReply = _isAdminMessage(message);
    if (!isReply && message.data['type'] != 'broadcast') return;

    if (isReply) {
      if (ChatPresence.isOpen) {
        ChatPresence.refreshNow?.call();
        return;
      }
      final userId = _session.state.user?.id;
      if (userId != null) unawaited(_unread.check(userId));
    } else {
      unawaited(_notifications.checkUnread());
    }

    final notification = message.notification;
    await _local.show(
      id:
          int.tryParse(
            '${message.data['message_id'] ?? message.data['broadcast_id'] ?? 0}',
          ) ??
          0,
      title: notification?.title ?? (isReply ? 'رد من الإدارة' : 'Crown Team'),
      body: notification?.body ?? '',
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@drawable/ic_stat_logo',
          color: const Color(0xFF10545B),
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      payload: isReply ? 'chat' : 'notifications',
    );
  }

  void _open(String route) {
    if (route == Routes.chat && ChatPresence.isOpen) return;
    if (_session.state.isAuthenticated) {
      _router?.push(route);
    } else {
      // Launched from a notification: wait until the session is restored.
      _openWhenSignedIn = route;
    }
  }
}
