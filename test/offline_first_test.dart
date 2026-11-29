import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:med_team2/core/lifecycle/connection_status.dart';
import 'package:med_team2/core/network/api_client.dart';
import 'package:med_team2/core/network/api_exception.dart';
import 'package:med_team2/core/state/resource_cubit.dart';
import 'package:med_team2/core/storage/user_cache.dart';
import 'package:med_team2/core/sync/outbox.dart';
import 'package:med_team2/features/chat/data/chat_repository.dart';
import 'package:mocktail/mocktail.dart';

/// The account cache, in memory.
class _MemCache extends UserCache {
  final _store = <String, Object?>{};

  @override
  Object? read(String key) => _store[key];

  @override
  Future<void> write(String key, Object? json) async => _store[key] = jsonDecode(jsonEncode(json));

  @override
  Future<void> remove(String key) async => _store.remove(key);
}

class _Api extends Mock implements ApiClient {}

const _offline = ApiException('تعذّر الاتصال بالخادم.');
const _refused = ApiException('مرفوض', statusCode: 422);

class _Fake extends ResourceCubit<List<int>> {
  _Fake(this._fetch, {this.cache});

  final Future<List<int>> Function() _fetch;
  final List<int>? cache;

  @override
  List<int>? readCache() => cache;

  @override
  Future<List<int>> fetch() => _fetch();
}

void main() {
  late _Api api;
  late _MemCache cache;
  late Outbox outbox;
  final sent = <String>[];

  setUp(() {
    api = _Api();
    cache = _MemCache();
    outbox = Outbox(api, cache);
    sent.clear();
    ConnectionStatus.offline.value = false;
  });

  void serverAnswers({Set<String> refuse = const {}, bool offline = false}) {
    when(() => api.post(any(), body: any(named: 'body'))).thenAnswer((call) async {
      final path = call.positionalArguments.first as String;
      if (offline) throw _offline;
      if (refuse.contains(path)) throw _refused;
      sent.add(path);
      return <String, dynamic>{};
    });
  }

  group('Outbox', () {
    test('the last answer to a question wins', () async {
      await outbox.add(const OutboxItem(path: '/q/1', key: 'answer:1', body: {'c': 1}));
      await outbox.add(const OutboxItem(path: '/q/1', key: 'answer:1', body: {'c': 2}));
      serverAnswers();
      await outbox.flush();
      expect(sent, ['/q/1']);
      verify(() => api.post('/q/1', body: {'c': 2})).called(1);
    });

    test('a toggle pressed twice offline sends nothing', () async {
      await outbox.add(const OutboxItem(path: '/t/7', key: 'task:7'), merge: OutboxMerge.cancelPair);
      await outbox.add(const OutboxItem(path: '/t/7', key: 'task:7'), merge: OutboxMerge.cancelPair);
      expect(outbox.isEmpty, isTrue);
    });

    test('sends in order, keeps everything while offline, drops what the server refuses', () async {
      await outbox.add(const OutboxItem(path: '/a', key: 'a'));
      await outbox.add(const OutboxItem(path: '/b', key: 'b'));
      await outbox.add(const OutboxItem(path: '/c', key: 'c'));

      serverAnswers(offline: true);
      await outbox.flush();
      expect(outbox.hasPending('a') && outbox.hasPending('c'), isTrue, reason: 'nothing lost offline');

      serverAnswers(refuse: {'/b'});
      await outbox.flush();
      expect(sent, ['/a', '/c']);
      expect(outbox.isEmpty, isTrue, reason: 'the refused one is not retried forever');
    });

    test('deleting a task drops its pending ticks', () async {
      await outbox.add(const OutboxItem(path: '/toggle/7', key: 'task:7'), merge: OutboxMerge.cancelPair);
      await outbox.dropFor('task:7');
      await outbox.add(const OutboxItem(path: '/delete/7', key: 'task:7'));
      serverAnswers();
      await outbox.flush();
      expect(sent, ['/delete/7']);
    });
  });

  group('ResourceCubit', () {
    test('offline with nothing local keeps loading (no error screen)', () async {
      final cubit = _Fake(() async => throw _offline);
      await cubit.load();
      expect(cubit.state.status, LoadStatus.loading);
      expect(cubit.state.error, isNull);
      await cubit.close();
    });

    test('offline with a local copy shows it', () async {
      final cubit = _Fake(() async => throw _offline, cache: [1, 2]);
      await cubit.load();
      expect(cubit.state.status, LoadStatus.success);
      expect(cubit.state.data, [1, 2]);
      await cubit.close();
    });

    test('a real server refusal is still shown', () async {
      final cubit = _Fake(() async => throw _refused);
      await cubit.load();
      expect(cubit.state.status, LoadStatus.failure);
      await cubit.close();
    });

    test('loads by itself when the connection comes back', () async {
      var online = false;
      final cubit = _Fake(() async => online ? [9] : throw _offline);
      await cubit.load();
      expect(cubit.state.status, LoadStatus.loading);

      online = true;
      ConnectionStatus.offline.value = true;
      ConnectionStatus.offline.value = false;
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.data, [9]);
      await cubit.close();
    });
  });

  group('Chat offline', () {
    test('a message written offline waits with a clock, then is sent', () async {
      final chat = ChatRepository(api, cache, outbox);
      ConnectionStatus.offline.value = true;

      final message = await chat.send('مرحبا');
      expect(message.pending, isTrue);
      expect(chat.pending().map((m) => m.content), ['مرحبا']);

      ConnectionStatus.offline.value = false;
      serverAnswers();
      await chat.sendPending();
      expect(sent, hasLength(1));
      expect(chat.pending(), isEmpty, reason: 'sent: the clock goes away');
    });
  });
}
