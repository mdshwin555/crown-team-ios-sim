import 'dart:async';

import '../../../../core/network/api_exception.dart';
import '../../../../core/session/session_cubit.dart';
import '../../../../core/session/session_state.dart';
import '../../../../core/state/resource_cubit.dart';
import '../../../exams/data/exam_models.dart';
import '../../data/favorites_repository.dart';

/// Favourite questions. App-scoped (the tab), reset per account.
class FavoritesCubit extends ResourceCubit<List<Question>> {
  FavoritesCubit(this._repository, SessionCubit session) {
    _sub = session.stream.listen(_onSession);
    _onSession(session.state);
  }

  final FavoritesRepository _repository;
  late final StreamSubscription<SessionState> _sub;
  int? _userId;

  void _onSession(SessionState session) {
    final id = session.isAuthenticated ? session.user!.id : null;
    if (id == _userId) return;
    _userId = id;
    reset();
    if (id != null) load();
  }

  @override
  List<Question>? readCache() => _userId == null ? null : _repository.cached();

  @override
  Future<List<Question>> fetch() => _repository.fetch();

  Future<void> refreshIfSignedIn() async {
    if (_userId != null) await load();
  }

  /// Removes a question from favourites; returns an error message if it failed.
  Future<String?> remove(int questionId) async {
    final before = state.data ?? const <Question>[];
    replaceData(before.where((q) => q.id != questionId).toList());
    try {
      final stillFavorite = await _repository.toggle(questionId);
      if (stillFavorite) {
        // It was not a favourite on the server; toggling added it back. Undo.
        await _repository.toggle(questionId);
      }
      return null;
    } on ApiException catch (e) {
      if (e.isNetwork) {
        // Offline: it stays removed and the server catches up later.
        await _repository.removeOffline(questionId);
        return null;
      }
      replaceData(before);
      return e.message;
    }
  }

  @override
  Future<void> close() async {
    await _sub.cancel();
    return super.close();
  }
}
