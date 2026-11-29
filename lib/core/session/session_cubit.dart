import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../network/api_client.dart';
import '../network/api_endpoints.dart';
import '../network/api_exception.dart';
import '../notifications/reminder_service.dart';
import '../storage/app_prefs.dart';
import '../storage/lecture_file_store.dart';
import '../../features/lecture_viewer/data/lecture_ink.dart';
import '../storage/secure_store.dart';
import '../storage/user_cache.dart';
import 'app_user.dart';
import 'session_state.dart';

/// Who is using the app. Every account-scoped cubit listens to this and
/// resets itself whenever the account changes, so switching accounts never
/// shows the previous account's data.
class SessionCubit extends Cubit<SessionState> {
  SessionCubit({
    required this._api,
    required this._secureStore,
    required this._prefs,
    required this._cache,
    required this._lectureFiles,
    required this._lectureInk,
    required this._reminders,
  })  : super(const SessionState.unknown()) {
    _api.onSessionExpired = _onSessionExpired;
  }

  final ApiClient _api;
  final SecureStore _secureStore;
  final AppPrefs _prefs;
  final UserCache _cache;
  final LectureFileStore _lectureFiles;
  final LectureInkStore _lectureInk;
  final ReminderService _reminders;

  bool _signingOut = false;

  final List<Future<void> Function()> _signOutHooks = [];

  AppUser? get user => state.user;

  /// Runs before a sign-out the user asked for, while the session still
  /// works (e.g. removing this phone's notification token from the server).
  void addSignOutHook(Future<void> Function() hook) => _signOutHooks.add(hook);

  /// Decides the first screen: onboarding, sign-in, or straight into the app.
  /// [minimum] keeps the splash on screen long enough to be seen.
  Future<void> restore({Duration minimum = Duration.zero}) async {
    final results = await Future.wait<Object?>(
        [_resolveInitialState(), Future<void>.delayed(minimum)]);
    emit(results.first! as SessionState);
    if (state.isAuthenticated) unawaited(refreshProfile());
  }

  Future<SessionState> _resolveInitialState() async {
    await _prefs.dropLegacyCaches();

    final token = await _secureStore.readToken();
    final stored = _prefs.lastUser;

    if (token != null && token.isNotEmpty) {
      final user = stored != null ? AppUser.fromJson(stored) : null;
      if (user != null && user.id != 0) {
        await _cache.openFor('user_${user.id}');
        return SessionState.authenticated(user);
      }
      // Signed in with the old app, which did not keep the full profile.
      try {
        final fresh = await _fetchProfile();
        await _prefs.setLastUser(fresh.toJson());
        await _cache.openFor('user_${fresh.id}');
        return SessionState.authenticated(fresh);
      } on ApiException catch (e) {
        if (e.isNetwork) {
          // Offline on the first launch after the update: the token is kept
          // and the next launch tries again.
          return const SessionState.unauthenticated(
              notice: 'تعذّر الاتصال بالخادم. تحقق من الإنترنت.');
        }
        await _secureStore.clearToken();
      }
    }

    return _prefs.onboardingSeen
        ? const SessionState.unauthenticated()
        : const SessionState.onboarding();
  }

  Future<void> finishOnboarding() async {
    await _prefs.setOnboardingSeen();
    emit(const SessionState.unauthenticated());
  }

  Future<void> signedIn({required String token, required AppUser user}) async {
    await _secureStore.writeToken(token);
    final previous = _prefs.lastUser;
    if (previous != null && AppUser.fromJson(previous).id != user.id) {
      // A different account on this phone: nothing of the previous one may remain.
      await _wipeLocalData(AppUser.fromJson(previous).id);
    }
    await _enter(user);
    unawaited(refreshProfile());
  }

  void continueAsGuest() => emit(const SessionState.guest());

  void leaveGuest() => emit(const SessionState.unauthenticated());

  /// Re-reads the profile (volunteer subjects can change from the dashboard
  /// at any time).
  Future<void> refreshProfile() async {
    if (!state.isAuthenticated) return;
    try {
      final fresh = await _fetchProfile();
      if (state.isAuthenticated &&
          fresh.id == state.user?.id &&
          fresh != state.user) {
        await _prefs.setLastUser(fresh.toJson());
        emit(SessionState.authenticated(fresh));
      }
    } on ApiException {
      // Offline or session problem; the interceptor handles 401/blocked.
    }
  }

  Future<void> deleteAccount() async {
    if (!state.isAuthenticated) return;
    await _api.post(ApiEndpoints.deleteAccount, body: {'confirm': true});
    await signOut(callServer: false, notice: 'تم حذف الحساب وبياناته');
  }

  Future<void> signOut({String? notice, bool callServer = true}) async {
    if (_signingOut) return;
    _signingOut = true;
    try {
      final userId = state.user?.id;
      if (callServer && state.isAuthenticated) {
        for (final hook in _signOutHooks) {
          try {
            await hook().timeout(const Duration(seconds: 4));
          } catch (_) {
            // Never block signing out.
          }
        }
        try {
          await _api.post(ApiEndpoints.logout);
        } on ApiException {
          // The local sign-out must happen even if the server is unreachable.
        }
      }
      await _secureStore.clearToken();
      if (userId != null) await _wipeLocalData(userId);
      await _prefs.setLastUser(null);
      emit(SessionState.unauthenticated(notice: notice));
    } finally {
      _signingOut = false;
    }
  }

  Future<void> _enter(AppUser user) async {
    await _prefs.setLastUser(user.toJson());
    await _cache.openFor('user_${user.id}');
    emit(SessionState.authenticated(user));
  }

  Future<void> _wipeLocalData(int userId) async {
    await _cache.deleteFor('user_$userId');
    await _lectureFiles.deleteForUser(userId);
    await _lectureInk.deleteForUser(userId);
    await _reminders.cancelAll();
  }

  Future<AppUser> _fetchProfile() async {
    final response = await _api.get(ApiEndpoints.profile);
    final data = response['data'];
    return AppUser.fromJson(
        data is Map ? Map<String, dynamic>.from(data) : const {});
  }

  Future<void> _onSessionExpired(ApiException reason) async {
    if (!state.isAuthenticated) return;
    await signOut(
      notice: reason.code == 'ACCOUNT_BLOCKED'
          ? reason.message
          : 'انتهت الجلسة، سجّل الدخول من جديد',
      callServer: false,
    );
  }
}
