import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';

import '../../features/favorites/presentation/cubit/favorites_cubit.dart';
import '../../features/subjects/presentation/cubit/subjects_cubit.dart';
import '../../features/tasks/presentation/cubit/tasks_cubit.dart';
import '../session/session_cubit.dart';
import '../session/session_state.dart';
import '../sync/offline_prefetch.dart';
import '../sync/outbox.dart';
import 'connection_status.dart';

/// Keeps data fresh in the background: when the app comes back to the
/// foreground (after 30s away) and when the connection returns, the
/// account-scoped data and the profile (volunteer status) are re-fetched.
class AppRefresher with WidgetsBindingObserver {
  AppRefresher({
    required this.session,
    required this.subjects,
    required this.tasks,
    required this.favorites,
    required this.outbox,
    required this.prefetch,
  });

  final SessionCubit session;
  final SubjectsCubit subjects;
  final TasksCubit tasks;
  final FavoritesCubit favorites;

  /// Changes made offline; sent before anything is reloaded, so a stale copy
  /// from the server never undoes them on screen.
  final Outbox outbox;

  /// Downloads subjects and exams for offline use in the background.
  final OfflinePrefetch prefetch;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  StreamSubscription<SessionState>? _sessionSub;
  DateTime? _pausedAt;
  bool _wasOffline = false;

  void start() {
    WidgetsBinding.instance.addObserver(this);
    _connectivitySub = Connectivity().onConnectivityChanged.listen((results) {
      final offline = results.every((r) => r == ConnectivityResult.none);
      if (_wasOffline && !offline) _refresh();
      _wasOffline = offline;
      ConnectionStatus.offline.value = offline;
    });
    unawaited(Connectivity().checkConnectivity().then((results) {
      _wasOffline = results.every((r) => r == ConnectivityResult.none);
      ConnectionStatus.offline.value = _wasOffline;
    }));
    // Signed in (app start or login): changes left from an offline session go out.
    _sessionSub = session.stream
        .where((s) => s.isAuthenticated)
        .distinct((a, b) => a.user?.id == b.user?.id)
        .listen((_) => _refresh());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _pausedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final away = _pausedAt == null ? Duration.zero : DateTime.now().difference(_pausedAt!);
      if (away > const Duration(seconds: 30)) _refresh();
    }
  }

  Future<void> _refresh() async {
    if (!session.state.isAuthenticated) return;
    await outbox.flush();
    unawaited(session.refreshProfile());
    unawaited(subjects.refreshIfSignedIn());
    unawaited(tasks.load());
    unawaited(favorites.refreshIfSignedIn());
    unawaited(prefetch.run());
  }

  Future<void> dispose() async {
    WidgetsBinding.instance.removeObserver(this);
    await _connectivitySub?.cancel();
    await _sessionSub?.cancel();
  }
}
