import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../lifecycle/connection_status.dart';
import '../network/api_exception.dart';

enum LoadStatus { initial, loading, success, failure }

/// State of one remote resource.
///  - [data] may be the cached copy while [refreshing] is true;
///  - [error] on a success state means "showing cached data, refresh failed".
class ResourceState<T> extends Equatable {
  const ResourceState({this.status = LoadStatus.initial, this.data, this.error, this.refreshing = false});

  final LoadStatus status;
  final T? data;
  final String? error;
  final bool refreshing;

  bool get isLoading => status == LoadStatus.loading;
  bool get hasData => data != null;

  @override
  List<Object?> get props => [status, data, error, refreshing];
}

/// Offline-first loading shared by every list/details screen:
/// show the local copy immediately and refresh from the network behind it.
///
/// No connection is never an error screen: with a local copy it stays on
/// screen; without one the screen keeps loading. Either way the cubit fetches
/// again by itself as soon as the connection is back. Real server errors
/// (a 403 "subscription required", a 404) still end in [LoadStatus.failure].
abstract class ResourceCubit<T> extends Cubit<ResourceState<T>> {
  ResourceCubit() : super(ResourceState<T>()) {
    ConnectionStatus.offline.addListener(_onConnectionChanged);
  }

  /// The last fetch failed for lack of a connection: retry when it returns,
  /// and every [_retryEvery] meanwhile (the phone may be online while the
  /// server is not reachable, which the connection signal does not see).
  bool _waitingForNetwork = false;
  Timer? _retry;
  static const _retryEvery = Duration(seconds: 15);

  void _onConnectionChanged() {
    if (!ConnectionStatus.offline.value && _waitingForNetwork && !isClosed) load();
  }

  void _setWaiting(bool waiting) {
    _waitingForNetwork = waiting;
    _retry?.cancel();
    _retry = waiting ? Timer(_retryEvery, () => isClosed ? null : load()) : null;
  }

  @override
  Future<void> close() {
    ConnectionStatus.offline.removeListener(_onConnectionChanged);
    _retry?.cancel();
    return super.close();
  }

  /// The account-scoped cached copy, if any.
  T? readCache() => null;

  Future<T> fetch();

  int _generation = 0;

  Future<void> load() async {
    if (isClosed) return;
    final generation = ++_generation;
    final cached = state.data ?? readCache();

    emit(ResourceState<T>(
      status: cached == null ? LoadStatus.loading : LoadStatus.success,
      data: cached,
      refreshing: cached != null,
    ));

    try {
      final fresh = await fetch();
      if (isClosed || generation != _generation) return;
      _setWaiting(false);
      emit(ResourceState<T>(status: LoadStatus.success, data: fresh));
    } on ApiException catch (e) {
      if (isClosed || generation != _generation) return;
      _setWaiting(e.isNetwork);
      if (cached != null) {
        // The local copy stays; [error] only tells the home header we are offline.
        emit(ResourceState<T>(status: LoadStatus.success, data: cached, error: e.message));
      } else if (e.isNetwork) {
        // Nothing local yet: keep loading until the connection comes back.
        emit(ResourceState<T>(status: LoadStatus.loading));
      } else {
        emit(ResourceState<T>(status: LoadStatus.failure, error: e.message));
      }
    }
  }

  /// Forgets everything (used when the account changes).
  void reset() {
    _generation++;
    _setWaiting(false);
    if (!isClosed) emit(ResourceState<T>());
  }

  /// Replace the data locally after a mutation (optimistic updates).
  void replaceData(T data) {
    if (!isClosed) emit(ResourceState<T>(status: LoadStatus.success, data: data));
  }
}
