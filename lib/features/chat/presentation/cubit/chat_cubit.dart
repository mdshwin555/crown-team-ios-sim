import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_exception.dart';
import '../../data/chat_presence.dart';
import '../../data/chat_repository.dart';
import '../../data/chat_unread.dart';

class ChatState extends Equatable {
  const ChatState({this.loading = true, this.messages = const [], this.sending = false, this.error});

  final bool loading;
  final List<ChatMessage> messages;
  final bool sending;
  final String? error;

  ChatState copyWith({bool? loading, List<ChatMessage>? messages, bool? sending, String? error}) => ChatState(
        loading: loading ?? this.loading,
        messages: messages ?? this.messages,
        sending: sending ?? this.sending,
        error: error,
      );

  @override
  List<Object?> get props => [loading, messages, sending, error];
}

/// Conversation with the administration. While the screen is open and the
/// app is in the foreground it asks every few seconds for messages newer
/// than the last one it has (usually an empty answer), so replies show up
/// on their own without reloading the whole thread.
class ChatCubit extends Cubit<ChatState> with WidgetsBindingObserver {
  ChatCubit(this._repository, this._unread, {required this.userId}) : super(const ChatState()) {
    WidgetsBinding.instance.addObserver(this);
    ChatPresence.isOpen = true;
    ChatPresence.refreshNow = _pollNew;
    _load();
  }

  static const _interval = Duration(seconds: 4);

  final ChatRepository _repository;
  final ChatUnread _unread;
  final int userId;
  final inputController = TextEditingController();
  final scrollController = ScrollController();
  Timer? _poll;

  /// The newest message the server has (pending ones have negative ids).
  int get _lastId => state.messages.where((m) => !m.pending).fold(0, (last, m) => m.id > last ? m.id : last);

  /// The local copy at once (pending messages at the end), then the server's.
  /// Offline is never an error: the thread just stays as it was.
  Future<void> _load() async {
    final cached = _repository.cached();
    final pending = _repository.pending();
    if (cached != null || pending.isNotEmpty) {
      emit(state.copyWith(loading: false, messages: [...?cached, ...pending]));
      _scrollToEnd();
    }
    await _refreshAll();
    if (!isClosed && state.loading) emit(state.copyWith(loading: false));
    _startPolling();
  }

  /// Sends what waited offline, then reloads the whole thread.
  Future<void> _refreshAll() async {
    try {
      await _repository.sendPending();
      final messages = await _repository.fetch();
      if (isClosed) return;
      emit(state.copyWith(loading: false, messages: [...messages, ..._repository.pending()]));
      _seen();
      _scrollToEnd();
    } on ApiException catch (e) {
      if (!isClosed && !e.isNetwork) emit(state.copyWith(loading: false, error: e.message));
    }
  }

  Future<void> _pollNew() async {
    if (isClosed || state.loading || state.sending) return;
    // Something waits to be sent: try it, and reload the thread around it.
    if (state.messages.any((m) => m.pending)) return _refreshAll();
    try {
      final newer = await _repository.fetch(afterId: _lastId);
      if (isClosed) return;
      // Older servers ignore after_id and send everything: keep only what's new.
      final known = state.messages.map((m) => m.id).toSet();
      final fresh = newer.where((m) => !known.contains(m.id)).toList();
      if (fresh.isEmpty) return;
      emit(state.copyWith(messages: [...state.messages, ...fresh]));
      _seen();
      _scrollToEnd();
    } on ApiException {
      // Silent: the next tick tries again.
    }
  }

  void _startPolling() {
    _poll?.cancel();
    if (!isClosed) _poll = Timer.periodic(_interval, (_) => _pollNew());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _pollNew();
      _startPolling();
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _poll?.cancel();
    }
  }

  Future<void> send() async {
    final text = inputController.text.trim();
    if (text.isEmpty || state.sending) return;
    emit(state.copyWith(sending: true));
    try {
      // Offline it comes back pending (with a clock) and is sent later.
      final message = await _repository.send(text);
      if (isClosed) return;
      inputController.clear();
      emit(state.copyWith(sending: false, messages: [...state.messages, message]));
      if (!message.pending) _seen();
      _scrollToEnd();
    } on ApiException catch (e) {
      if (!isClosed) emit(state.copyWith(sending: false, error: e.message));
    }
  }

  void _seen() {
    if (state.messages.isNotEmpty) _unread.markSeen(userId, _lastId);
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Future<void> close() {
    WidgetsBinding.instance.removeObserver(this);
    ChatPresence.isOpen = false;
    ChatPresence.refreshNow = null;
    _poll?.cancel();
    inputController.dispose();
    scrollController.dispose();
    return super.close();
  }
}
