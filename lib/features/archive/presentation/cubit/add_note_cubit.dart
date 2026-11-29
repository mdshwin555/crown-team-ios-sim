import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_exception.dart';
import '../../data/volunteer_note.dart';
import '../../data/volunteer_notes_repository.dart';

class AddNoteState extends Equatable {
  const AddNoteState({required this.pageNumber, this.type = NoteType.correction, this.submitting = false, this.error, this.sent = false});

  final int pageNumber;
  final NoteType type;
  final bool submitting;
  final String? error;
  final bool sent;

  AddNoteState copyWith({int? pageNumber, NoteType? type, bool? submitting, String? error, bool? sent}) => AddNoteState(
        pageNumber: pageNumber ?? this.pageNumber,
        type: type ?? this.type,
        submitting: submitting ?? this.submitting,
        error: error,
        sent: sent ?? this.sent,
      );

  @override
  List<Object?> get props => [pageNumber, type, submitting, error, sent];
}

/// "إضافة ملاحظة" from inside an archive lecture. The page number starts as
/// the page the volunteer is looking at.
class AddNoteCubit extends Cubit<AddNoteState> {
  AddNoteCubit(this._repository, {required this.lectureId, required int currentPage, required this.pageCount})
      : super(AddNoteState(pageNumber: currentPage < 1 ? 1 : currentPage));

  final VolunteerNotesRepository _repository;
  final int lectureId;
  final int pageCount;
  final formKey = GlobalKey<FormState>();
  final bodyController = TextEditingController();

  void setType(NoteType type) => emit(state.copyWith(type: type));

  void changePage(int delta) {
    final next = state.pageNumber + delta;
    final max = pageCount > 0 ? pageCount : 5000;
    if (next >= 1 && next <= max) emit(state.copyWith(pageNumber: next));
  }

  Future<void> submit() async {
    if (state.submitting || !(formKey.currentState?.validate() ?? false)) return;
    emit(state.copyWith(submitting: true));
    try {
      await _repository.add(
        lectureId: lectureId,
        pageNumber: state.pageNumber,
        type: state.type,
        body: bodyController.text.trim(),
      );
      if (!isClosed) emit(state.copyWith(submitting: false, sent: true));
    } on ApiException catch (e) {
      if (!isClosed) emit(state.copyWith(submitting: false, error: e.message));
    }
  }

  @override
  Future<void> close() {
    bodyController.dispose();
    return super.close();
  }
}
