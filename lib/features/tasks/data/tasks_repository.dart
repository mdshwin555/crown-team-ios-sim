import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/storage/user_cache.dart';
import '../../../core/sync/outbox.dart';
import '../../../core/utils/json_x.dart';
import 'task.dart';

class TasksRepository {
  TasksRepository(this._api, this._cache, this._outbox);

  final ApiClient _api;
  final UserCache _cache;
  final Outbox _outbox;

  static const _key = 'tasks';

  List<StudyTask>? cached() {
    final raw = _cache.read(_key);
    if (raw is! List) return null;
    return raw.whereType<Map>().map((e) => StudyTask.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<List<StudyTask>> fetchAll() async {
    final response = await _api.get(ApiEndpoints.tasks);
    final tasks = response.list('data').map(StudyTask.fromJson).toList();
    await _save(tasks);
    return tasks;
  }

  Future<void> _save(List<StudyTask> tasks) => _cache.write(_key, tasks.map((t) => t.toJson()).toList());

  Future<StudyTask> create({
    required String title,
    required String description,
    required DateTime scheduledAt,
    DateTime? remindAt,
    String color = '#10545B',
  }) async {
    final response = await _api.post(ApiEndpoints.tasks, body: {
      'title': title,
      'desc': description,
      'scheduled_at': scheduledAt.toUtc().toIso8601String(),
      if (remindAt != null) 'remind_at': remindAt.toUtc().toIso8601String(),
      'color': color,
    });
    return StudyTask.fromJson(response.object('data'));
  }

  Future<StudyTask> update(
    int id, {
    required String title,
    required String description,
    required DateTime scheduledAt,
    DateTime? remindAt,
    String? color,
  }) async {
    final response = await _api.post(ApiEndpoints.updateTask(id), body: {
      'title': title,
      'desc': description,
      'scheduled_at': scheduledAt.toUtc().toIso8601String(),
      'remind_at': remindAt?.toUtc().toIso8601String(),
      'color': ?color,
    });
    return StudyTask.fromJson(response.object('data'));
  }

  Future<StudyTask> toggle(int id) async {
    final response = await _api.post(ApiEndpoints.toggleTask(id));
    return StudyTask.fromJson(response.object('data'));
  }

  Future<void> delete(int id) => _api.post(ApiEndpoints.deleteTask(id));

  /// Ticked or unticked without a connection (two ticks undo each other).
  Future<void> toggleOffline(int id) => _outbox.add(
        OutboxItem(path: ApiEndpoints.toggleTask(id), key: 'task:$id'),
        merge: OutboxMerge.cancelPair,
      );

  /// Deleted without a connection: its pending ticks no longer matter.
  Future<void> deleteOffline(int id) async {
    await _outbox.dropFor('task:$id');
    await _outbox.add(OutboxItem(path: ApiEndpoints.deleteTask(id), key: 'task:$id'));
  }

  Future<void> saveLocal(List<StudyTask> tasks) => _save(tasks);
}
