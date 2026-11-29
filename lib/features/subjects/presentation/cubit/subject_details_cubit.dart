import '../../../../core/state/resource_cubit.dart';
import '../../data/models/subject_details.dart';
import '../../data/subjects_repository.dart';

class SubjectDetailsCubit extends ResourceCubit<SubjectDetails> {
  SubjectDetailsCubit(this._repository, this.subjectId) {
    load();
  }

  final SubjectsRepository _repository;
  final int subjectId;

  @override
  SubjectDetails? readCache() => _repository.cachedDetails(subjectId);

  @override
  Future<SubjectDetails> fetch() => _repository.fetchDetails(subjectId);
}
