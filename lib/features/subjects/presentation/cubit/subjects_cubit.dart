import 'dart:async';

import '../../../../core/session/session_cubit.dart';
import '../../../../core/session/session_state.dart';
import '../../../../core/state/resource_cubit.dart';
import '../../data/models/subject.dart';
import '../../data/subjects_repository.dart';

/// All subjects (home grid) and, filtered, the subscribed ones ("محاضراتي").
/// App-scoped: reloads when the account changes and when the app resumes.
class SubjectsCubit extends ResourceCubit<List<Subject>> {
  SubjectsCubit(this._repository, SessionCubit session) {
    _sessionSub = session.stream.listen(_onSession);
    _onSession(session.state);
  }

  final SubjectsRepository _repository;
  late final StreamSubscription<SessionState> _sessionSub;
  int? _userId;

  void _onSession(SessionState session) {
    final userId = session.isAuthenticated ? session.user!.id : null;
    if (userId == _userId) return;
    _userId = userId;
    reset();
    if (userId != null) load();
  }

  @override
  List<Subject>? readCache() => _userId == null ? null : _repository.cachedSubjects();

  @override
  Future<List<Subject>> fetch() => _repository.fetchSubjects();

  Future<void> refreshIfSignedIn() async {
    if (_userId != null) await load();
  }

  /// After a successful subscription, before the next refresh lands.
  void markSubscribed(int subjectId) {
    final current = state.data;
    if (current == null) return;
    replaceData([for (final s in current) s.id == subjectId ? s.copyWith(isSubscribed: true) : s]);
  }

  @override
  Future<void> close() async {
    await _sessionSub.cancel();
    return super.close();
  }
}
