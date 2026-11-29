import '../../../../core/state/resource_cubit.dart';
import '../../../subjects/data/subjects_repository.dart';

/// "مواد الأرشيف": subjects the student volunteers in, with archive lectures.
class ArchiveCubit extends ResourceCubit<List<ArchiveSubject>> {
  ArchiveCubit(this._repository) {
    load();
  }

  final SubjectsRepository _repository;

  @override
  List<ArchiveSubject>? readCache() => _repository.cachedArchive();

  @override
  Future<List<ArchiveSubject>> fetch() => _repository.fetchArchive();
}
