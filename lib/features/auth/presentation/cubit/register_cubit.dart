import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/utils/phone_number.dart';
import '../../data/auth_repository.dart';

class RegisterState extends Equatable {
  const RegisterState({this.dob, this.submitting = false, this.error, this.otpRequest});

  final DateTime? dob;
  final bool submitting;
  final String? error;
  final OtpRequest? otpRequest;

  @override
  List<Object?> get props => [dob, submitting, error, otpRequest];
}

class RegisterCubit extends Cubit<RegisterState> {
  RegisterCubit(this._repository) : super(const RegisterState());

  final AuthRepository _repository;
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final universityController = TextEditingController();

  void setDob(DateTime? value) => emit(RegisterState(dob: value));

  Future<void> submit() async {
    if (state.submitting || !(formKey.currentState?.validate() ?? false)) return;

    emit(RegisterState(dob: state.dob, submitting: true));
    try {
      final request = await _repository.register(
        name: nameController.text.trim(),
        phone: PhoneNumber.normalize(phoneController.text),
        university: universityController.text.trim(),
        dob: state.dob,
      );
      if (!isClosed) emit(RegisterState(dob: state.dob, otpRequest: request));
    } on ApiException catch (e) {
      if (!isClosed) emit(RegisterState(dob: state.dob, error: e.message));
    }
  }

  @override
  Future<void> close() {
    nameController.dispose();
    phoneController.dispose();
    universityController.dispose();
    return super.close();
  }
}
