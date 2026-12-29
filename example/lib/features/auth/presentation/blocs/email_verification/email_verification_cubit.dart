import 'dart:async';

import 'package:clean_code_core/clean_code_core.dart';
import 'package:clean_code_core_example/features/auth/data/models/forgot_password_request_model.dart';
import 'package:clean_code_core_example/features/auth/domain/usecases/forgot_password_usecase.dart';
import 'package:clean_code_core_example/features/auth/domain/usecases/verify_email_usecase.dart';
import 'package:clean_code_core_example/features/auth/presentation/blocs/email_verification/email_verification_state.dart';

@injectable
class EmailVerificationCubit extends FormCubit<EmailVerificationState> {
  final VerifyEmailUseCase _verifyEmailUseCase;
  final ForgotPasswordUseCase _forgotPasswordUseCase;
  Timer? _timer;

  EmailVerificationCubit(this._verifyEmailUseCase, this._forgotPasswordUseCase)
    : super(EmailVerificationState.initial());

  void init(String email) {
    emit(state.copyWith(email: email));
    _startCountdown();
  }

  void onOtpChanged(String value) =>
      emit(state.copyWith(otpCode: state.otpCode(value)));

  void _startCountdown() {
    _timer?.cancel();
    emit(state.copyWith(resendCountdown: 60, canResend: false));
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (state.resendCountdown <= 1) {
        timer.cancel();
        emit(state.copyWith(resendCountdown: 0, canResend: true));
      } else {
        emit(state.copyWith(resendCountdown: state.resendCountdown - 1));
      }
    });
  }

  Future<void> resendCode() async {
    if (!state.canResend) return;
    _startCountdown();
    final result = await _forgotPasswordUseCase(
      ForgotPasswordRequestModel(email: state.email),
    );
    result.when(
      success: (_) => emitEffect(
        const ShowToastEffect('A fresh verification code has been dispatched.'),
      ),
      error: (failure) => emitEffect(ShowToastEffect(failure.errorMessage)),
    );
  }

  @override
  Future<Result<dynamic>> performSubmit() {
    return _verifyEmailUseCase(state.toDto());
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
