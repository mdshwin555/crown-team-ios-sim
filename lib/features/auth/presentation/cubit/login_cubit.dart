import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/utils/phone_number.dart';
import '../../data/auth_repository.dart';

class LoginState extends Equatable {
  const LoginState({this.submitting = false, this.error, this.otpRequest});

  final bool submitting;
  final String? error;

  /// Set once the code was sent; the screen then opens the OTP page.
  final OtpRequest? otpRequest;

  @override
  List<Object?> get props => [submitting, error, otpRequest];
}

class LoginCubit extends Cubit<LoginState> {
  LoginCubit(this._repository) : super(const LoginState());

  final AuthRepository _repository;
  final formKey = GlobalKey<FormState>();
  final phoneController = TextEditingController();

  Future<void> submit() async {
    if (state.submitting || !(formKey.currentState?.validate() ?? false)) return;

    emit(const LoginState(submitting: true));
    try {
      final request = await _repository.requestLoginOtp(PhoneNumber.normalize(phoneController.text));
      if (!isClosed) emit(LoginState(otpRequest: request));
    } on ApiException catch (e) {
      if (!isClosed) emit(LoginState(error: e.message));
    }
  }

  @override
  Future<void> close() {
    phoneController.dispose();
    return super.close();
  }
}
