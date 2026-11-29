import '../../../../core/network/api_exception.dart';
import '../../../../core/notifications/reminder_service.dart';
import '../../../../core/state/resource_cubit.dart';
import '../../data/review_sheet.dart';
import '../../data/reviews_repository.dart';

/// Spaced-review intervals offered after reviewing a sheet.
enum ReviewEase {
  hard('صعب', 'بعد أسبوع', Duration(days: 7)),
  medium('متوسط', 'بعد 15 يوم', Duration(days: 15)),
  easy('سهل', 'بعد شهر', Duration(days: 30));

  const ReviewEase(this.label, this.hint, this.interval);

  final String label;
  final String hint;
  final Duration interval;
}

/// Review sheets of one subject (or all of them when [subjectId] is null).
class ReviewsCubit extends ResourceCubit<List<ReviewSheet>> {
  ReviewsCubit(this._repository, this._reminders, {this.subjectId}) {
    load();
  }

  final ReviewsRepository _repository;
  final ReminderService _reminders;
  final int? subjectId;

  List<ReviewSheet> _filter(List<ReviewSheet> all) =>
      subjectId == null ? all : all.where((s) => s.subjectId == subjectId).toList();

  @override
  List<ReviewSheet>? readCache() {
    final cached = _repository.cached();
    return cached == null ? null : _filter(cached);
  }

  @override
  Future<List<ReviewSheet>> fetch() async => _filter(await _repository.fetchAll());

  /// Moves the next review by the chosen interval and schedules a reminder.
  /// Returns an error message or null.
  Future<String?> evaluate(ReviewSheet sheet, ReviewEase ease) async {
    final next = DateTime.now().add(ease.interval);
    try {
      final updated = await _repository.update(sheet.id, reviewAt: next);
      _replace(updated);
      await _reminders.schedule(
        id: _reminderId(sheet.id),
        title: '📚 حان وقت مراجعة: ${sheet.title}',
        body: sheet.lectureTitle ?? 'ورقة مراجعة',
        at: DateTime(next.year, next.month, next.day, 9),
      );
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  Future<String?> delete(ReviewSheet sheet) async {
    final before = state.data ?? const <ReviewSheet>[];
    replaceData(before.where((s) => s.id != sheet.id).toList());
    try {
      await _repository.delete(sheet.id);
      await _reminders.cancel(_reminderId(sheet.id));
      return null;
    } on ApiException catch (e) {
      replaceData(before);
      return e.message;
    }
  }

  void _replace(ReviewSheet sheet) {
    final current = state.data ?? const <ReviewSheet>[];
    replaceData([for (final s in current) s.id == sheet.id ? sheet : s]);
  }

  /// Review reminders use ids far from task ids.
  static int _reminderId(int sheetId) => 1000000000 + sheetId;
}
