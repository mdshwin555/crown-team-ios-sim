import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/platform_features.dart';
import '../../../../core/network/api_exception.dart';
import '../../data/subjects_repository.dart';

enum SubscribeStep { checkingPayment, paymentDisabled, enterCode, submitting, done }

class SubscribeState extends Equatable {
  const SubscribeState({this.step = SubscribeStep.checkingPayment, this.error, this.message});

  final SubscribeStep step;
  final String? error;
  final String? message;

  SubscribeState copyWith({SubscribeStep? step, String? error, String? message}) =>
      SubscribeState(step: step ?? this.step, error: error, message: message ?? this.message);

  @override
  List<Object?> get props => [step, error, message];
}

/// Code activation on supported platforms. iOS never checks the remote flag
/// or redeems a code, including when called without the subscription UI.
class SubscribeCubit extends Cubit<SubscribeState> {
  SubscribeCubit(this._repository, this.subjectId) : super(const SubscribeState()) {
    _checkPayment();
  }

  final SubjectsRepository _repository;
  final int subjectId;
  final TextEditingController codeController = TextEditingController();

  Future<void> _checkPayment() async {
    if (!PlatformFeatures.courseActivation) {
      emit(state.copyWith(step: SubscribeStep.paymentDisabled));
      return;
    }
    try {
      final enabled = await _repository.inAppPaymentEnabled();
      if (!isClosed) {
        emit(state.copyWith(step: enabled ? SubscribeStep.enterCode : SubscribeStep.paymentDisabled));
      }
    } on ApiException {
      // Unknown status: let the student type a code anyway.
      if (!isClosed) emit(state.copyWith(step: SubscribeStep.enterCode));
    }
  }

  Future<void> submit([String? scanned]) async {
    if (!PlatformFeatures.courseActivation) return;
    final code = (scanned ?? codeController.text).trim();
    if (code.length < 6) {
      emit(state.copyWith(step: SubscribeStep.enterCode, error: 'أدخل كود الاشتراك كاملاً'));
      return;
    }
    if (scanned != null) codeController.text = scanned;

    emit(state.copyWith(step: SubscribeStep.submitting));
    try {
      final message = await _repository.subscribe(subjectId, code);
      if (!isClosed) {
        emit(state.copyWith(step: SubscribeStep.done, message: message));
      }
    } on ApiException catch (e) {
      if (!isClosed) {
        emit(state.copyWith(step: SubscribeStep.enterCode, error: e.message));
      }
    }
  }

  @override
  Future<void> close() {
    codeController.dispose();
    return super.close();
  }
}
