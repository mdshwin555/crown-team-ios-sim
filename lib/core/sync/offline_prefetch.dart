import '../../features/exams/data/exams_repository.dart';
import '../../features/subjects/data/subjects_repository.dart';
import '../network/api_exception.dart';

/// Fills the phone's local copies in the background while online, so the
/// student never has to open a subject or an exam first for it to work
/// offline: every subject's details, then every exam they can open.
///
/// One request at a time, at most every [_every]; it stops quietly at the
/// first lost connection and carries on next time.
class OfflinePrefetch {
  OfflinePrefetch(this._subjects, this._exams);

  final SubjectsRepository _subjects;
  final ExamsRepository _exams;

  static const _every = Duration(minutes: 30);
  DateTime? _lastRun;
  bool _running = false;

  Future<void> run({bool force = false}) async {
    if (_running) return;
    final last = _lastRun;
    if (!force && last != null && DateTime.now().difference(last) < _every) return;
    _running = true;
    try {
      final subjects = await _subjects.fetchSubjects();
      for (final subject in subjects) {
        final details = await _subjects.fetchDetails(subject.id);
        for (final exam in details.exams.where((e) => e.canAccess)) {
          await _skipRefused(() => _exams.fetchExam(exam.id));
        }
      }
      _lastRun = DateTime.now();
    } on ApiException {
      // Lost the connection: what was fetched is kept; the rest waits for next time.
    } finally {
      _running = false;
    }
  }

  /// One item the server refuses (a 403, a 404) is skipped; only a lost
  /// connection stops the whole run.
  Future<void> _skipRefused(Future<Object?> Function() fetch) async {
    try {
      await fetch();
    } on ApiException catch (e) {
      if (e.isNetwork) rethrow;
    }
  }
}
