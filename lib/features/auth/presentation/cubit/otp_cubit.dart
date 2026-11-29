import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/session/session_cubit.dart';
import '../../data/auth_repository.dart';

class OtpState extends Equatable {
  const OtpState({
    this.secondsLeft = OtpCubit.resendSeconds,
    this.verifying = false,
    this.resending = false,
    this.error,
    this.info,
  });

  final int secondsLeft;
  final bool verifying;
  final bool resending;
  final String? error;
  final String? info;

  bool get canResend => secondsLeft == 0 && !resending;

  OtpState copyWith({int? secondsLeft, bool? verifying, bool? resending, String? error, String? info}) => OtpState(
        secondsLeft: secondsLeft ?? this.secondsLeft,
        verifying: verifying ?? this.verifying,
        resending: resending ?? this.resending,
        error: error,
        info: info,
      );

  @override
  List<Object?> get props => [secondsLeft, verifying, resending, error, info];
}

/// OTP entry with a real resend: it asks the server for a new code (the old
/// screen only showed "sent" without calling anything).
class OtpCubit extends Cubit<OtpState> {
  OtpCubit({required this._repository, required this._session, required this.request})
      : super(const OtpState()) {
    if (request.testOtp != null) pinController.text = request.testOtp!;
    _startTimer();
  }

  static const int resendSeconds = 60;
  static const int length = 5;

  final AuthRepository _repository;
  final SessionCubit _session;
  final OtpRequest request;
  final pinController = TextEditingController();
  final focusNode = FocusNode();
  Timer? _timer;

  void _startTimer() {
    _timer?.cancel();
    emit(state.copyWith(secondsLeft: resendSeconds));
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (isClosed) return timer.cancel();
      final next = state.secondsLeft - 1;
      emit(state.copyWith(secondsLeft: next < 0 ? 0 : next));
      if (next <= 0) timer.cancel();
    });
  }

  Future<void> verify() async {
    final code = pinController.text.trim();
    if (code.length != length) {
      emit(state.copyWith(error: 'أدخل رمز التحقق المكوّن من $length أرقام'));
      return;
    }
    if (state.verifying) return;

    emit(state.copyWith(verifying: true));
    try {
      final result = await _repository.verify(request.phone, code);
      // The router leaves this screen as soon as the session becomes authenticated.
      await _session.signedIn(token: result.token, user: result.user);
    } on ApiException catch (e) {
      if (!isClosed) {
        pinController.clear();
        emit(state.copyWith(verifying: false, error: e.message));
      }
    }
  }

  Future<void> resend() async {
    if (!state.canResend) return;
    emit(state.copyWith(resending: true));
    try {
      final fresh = await _repository.requestLoginOtp(request.phone);
      if (isClosed) return;
      if (fresh.testOtp != null) pinController.text = fresh.testOtp!;
      emit(state.copyWith(resending: false, info: 'تم إرسال رمز تحقق جديد'));
      _startTimer();
    } on ApiException catch (e) {
      if (!isClosed) emit(state.copyWith(resending: false, error: e.message));
    }
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    pinController.dispose();
    focusNode.dispose();
    return super.close();
  }
}
