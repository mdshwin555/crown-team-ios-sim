import '../../../../core/state/resource_cubit.dart';
import '../../data/volunteer_note.dart';
import '../../data/volunteer_notes_repository.dart';

/// "ملاحظاتي": the volunteer's notes with their status and the admin reply.
class MyNotesCubit extends ResourceCubit<List<VolunteerNote>> {
  MyNotesCubit(this._repository, {this.lectureId}) {
    load();
  }

  final VolunteerNotesRepository _repository;

  /// When set, only the notes of one lecture (shown inside the viewer).
  final int? lectureId;

  @override
  List<VolunteerNote>? readCache() {
    final notes = _repository.cachedMine();
    if (notes == null) return null;
    return lectureId == null ? notes : notes.where((n) => n.lectureId == lectureId).toList();
  }

  @override
  Future<List<VolunteerNote>> fetch() async {
    final notes = await _repository.fetchMine();
    return lectureId == null ? notes : notes.where((n) => n.lectureId == lectureId).toList();
  }
}
