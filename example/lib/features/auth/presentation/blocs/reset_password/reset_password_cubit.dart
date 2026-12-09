import 'package:clean_code_core/clean_code_core.dart';
import 'package:clean_code_core_example/features/auth/domain/usecases/reset_password_usecase.dart';
import 'package:clean_code_core_example/features/auth/presentation/blocs/reset_password/reset_password_state.dart';

@injectable
class ResetPasswordCubit extends FormCubit<ResetPasswordState> {
  final ResetPasswordUseCase _resetPasswordUseCase;

  ResetPasswordCubit(this._resetPasswordUseCase)
    : super(ResetPasswordState.initial());

  void init(String email, {String? defaultOtp}) {
    var initial = state.copyWith(email: email);
    if (defaultOtp != null && defaultOtp.isNotEmpty) {
      initial = initial.copyWith(otpCode: state.otpCode(defaultOtp));
    }
    emit(initial);
  }

  void onOtpChanged(String value) =>
      emit(state.copyWith(otpCode: state.otpCode(value)));

  void onNewPasswordChanged(String value) =>
      emit(state.copyWith(newPassword: state.newPassword(value)));

  void onConfirmPasswordChanged(String value) =>
      emit(state.copyWith(confirmPassword: state.confirmPassword(value)));

  void toggleNewPasswordVisibility() =>
      emit(state.copyWith(isNewPasswordObscured: !state.isNewPasswordObscured));

  void toggleConfirmPasswordVisibility() => emit(
    state.copyWith(isConfirmPasswordObscured: !state.isConfirmPasswordObscured),
  );

  void reset() => emit(ResetPasswordState.initial());

  @override
  Future<Result<dynamic>> performSubmit() {
    if (state.newPassword.value != state.confirmPassword.value) {
      return Future.value(
        const Result.error(ValidationFailure('Passwords do not match')),
      );
    }
    return _resetPasswordUseCase(state.toDto());
  }
}
