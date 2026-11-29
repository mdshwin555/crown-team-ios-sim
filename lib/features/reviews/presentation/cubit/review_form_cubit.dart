import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_exception.dart';
import '../../data/reviews_repository.dart';

class ReviewFormState extends Equatable {
  const ReviewFormState({required this.reviewAt, this.saving = false, this.error, this.saved = false});

  final DateTime reviewAt;
  final bool saving;
  final String? error;
  final bool saved;

  ReviewFormState copyWith({DateTime? reviewAt, bool? saving, String? error, bool? saved}) => ReviewFormState(
        reviewAt: reviewAt ?? this.reviewAt,
        saving: saving ?? this.saving,
        error: error,
        saved: saved ?? this.saved,
      );

  @override
  List<Object?> get props => [reviewAt, saving, error, saved];
}

/// "إضافة ورقة مراجعة" from inside a lecture.
class ReviewFormCubit extends Cubit<ReviewFormState> {
  ReviewFormCubit(this._repository, {required this.lectureId, required String lectureTitle})
      : super(ReviewFormState(reviewAt: DateTime.now().add(const Duration(days: 7)))) {
    titleController.text = lectureTitle;
  }

  final ReviewsRepository _repository;
  final int lectureId;
  final formKey = GlobalKey<FormState>();
  final titleController = TextEditingController();
  final descriptionController = TextEditingController();

  void setDate(DateTime date) => emit(state.copyWith(reviewAt: date));

  Future<void> save() async {
    if (state.saving || !(formKey.currentState?.validate() ?? false)) return;
    emit(state.copyWith(saving: true));
    try {
      await _repository.create(
        lectureId: lectureId,
        title: titleController.text.trim(),
        description: descriptionController.text.trim(),
        reviewAt: state.reviewAt,
      );
      if (!isClosed) emit(state.copyWith(saving: false, saved: true));
    } on ApiException catch (e) {
      if (!isClosed) emit(state.copyWith(saving: false, error: e.message));
    }
  }

  @override
  Future<void> close() {
    titleController.dispose();
    descriptionController.dispose();
    return super.close();
  }
}
