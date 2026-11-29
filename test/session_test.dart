import 'package:flutter_test/flutter_test.dart';
import 'package:med_team2/core/network/api_client.dart';
import 'package:med_team2/core/network/api_exception.dart';
import 'package:med_team2/core/notifications/reminder_service.dart';
import 'package:med_team2/core/session/app_user.dart';
import 'package:med_team2/core/session/session_cubit.dart';
import 'package:med_team2/core/session/session_state.dart';
import 'package:med_team2/core/storage/app_prefs.dart';
import 'package:med_team2/core/storage/lecture_file_store.dart';
import 'package:med_team2/core/storage/secure_store.dart';
import 'package:med_team2/core/storage/user_cache.dart';
import 'package:med_team2/features/lecture_viewer/data/lecture_ink.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Api extends Mock implements ApiClient {}

class _Secure extends Mock implements SecureStore {}

class _Cache extends Mock implements UserCache {}

class _Files extends Mock implements LectureFileStore {}

class _Ink extends Mock implements LectureInkStore {}

class _Reminders extends Mock implements ReminderService {}

const _first = AppUser(id: 1, name: 'الأول', phone: '+963900000001');
const _second = AppUser(id: 2, name: 'الثاني', phone: '+963900000002');

/// The bug the client reported: after signing out and into another account
/// the app showed the previous account's cached data. Every account now has
/// its own cache, wiped on sign-out and on switching accounts.
void main() {
  late _Api api;
  late _Secure secure;
  late _Cache cache;
  late _Files files;
  late _Ink ink;
  late _Reminders reminders;
  late SessionCubit session;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    api = _Api();
    secure = _Secure();
    cache = _Cache();
    files = _Files();
    ink = _Ink();
    reminders = _Reminders();
    when(() => secure.writeToken(any())).thenAnswer((_) async {});
    when(() => secure.clearToken()).thenAnswer((_) async {});
    when(() => cache.openFor(any())).thenAnswer((_) async {});
    when(() => cache.deleteFor(any())).thenAnswer((_) async {});
    when(() => files.deleteForUser(any())).thenAnswer((_) async {});
    when(() => ink.deleteForUser(any())).thenAnswer((_) async {});
    when(() => reminders.cancelAll()).thenAnswer((_) async {});
    when(() => api.get('/profile')).thenThrow(const ApiException('offline'));
    when(() => api.post('/logout')).thenAnswer((_) async => {});

    session = SessionCubit(
      api: api,
      secureStore: secure,
      prefs: AppPrefs(await SharedPreferences.getInstance()),
      cache: cache,
      lectureFiles: files,
      lectureInk: ink,
      reminders: reminders,
    );
  });

  tearDown(() => session.close());

  test('deleting the account calls the server before wiping local data',
      () async {
    when(() => api.post('/profile/delete', body: {'confirm': true}))
        .thenAnswer((_) async => {});
    await session.signedIn(token: 't1', user: _first);

    await session.deleteAccount();

    verify(() => api.post('/profile/delete', body: {'confirm': true}))
        .called(1);
    verify(() => ink.deleteForUser(1)).called(1);
    verify(() => files.deleteForUser(1)).called(1);
    verify(() => secure.clearToken()).called(1);
    verifyNever(() => api.post('/logout'));
    expect(session.state.status, SessionStatus.unauthenticated);
  });

  test('a failed deletion keeps the signed-in account and its local data',
      () async {
    when(() => api.post('/profile/delete', body: {'confirm': true}))
        .thenThrow(const ApiException('offline'));
    await session.signedIn(token: 't1', user: _first);

    await expectLater(session.deleteAccount(), throwsA(isA<ApiException>()));

    expect(session.state.isAuthenticated, isTrue);
    verifyNever(() => files.deleteForUser(any()));
    verifyNever(() => secure.clearToken());
  });

  test('signing out wipes the account cache, downloaded lectures and reminders',
      () async {
    await session.signedIn(token: 't1', user: _first);
    expect(session.state.isAuthenticated, isTrue);
    verify(() => cache.openFor('user_1')).called(1);

    await session.signOut();

    expect(session.state.status, SessionStatus.unauthenticated);
    verify(() => api.post('/logout')).called(1);
    verify(() => secure.clearToken()).called(1);
    verify(() => cache.deleteFor('user_1')).called(1);
    verify(() => files.deleteForUser(1)).called(1);
    verify(() => reminders.cancelAll()).called(1);
  });

  test('a different account on the same phone never sees the previous one',
      () async {
    await session.signedIn(token: 't1', user: _first);
    // e.g. the token expired without a clean sign-out, then someone else signs in
    await session.signedIn(token: 't2', user: _second);

    verify(() => cache.deleteFor('user_1')).called(1);
    verify(() => files.deleteForUser(1)).called(1);
    verify(() => cache.openFor('user_2')).called(1);
    expect(session.state.user, _second);
  });

  test('a 401 from the server signs the user out with a notice', () async {
    await session.signedIn(token: 't1', user: _first);
    final handler = verify(() => api.onSessionExpired = captureAny())
        .captured
        .single as SessionExpiredHandler;

    await handler(const ApiException('Unauthenticated.', statusCode: 401));

    expect(session.state.status, SessionStatus.unauthenticated);
    expect(session.state.notice, isNotNull);
    verifyNever(() => api.post('/logout'));
  });
}
