import 'package:clean_code_core/clean_code_core.dart';
import 'package:clean_code_core_example/features/auth/domain/usecases/login_usecase.dart';
import 'package:clean_code_core_example/features/auth/presentation/blocs/login/login_state.dart';

@injectable
class LoginCubit extends FormCubit<LoginState> {
  final LoginUseCase _loginUseCase;

  LoginCubit(this._loginUseCase) : super(LoginState.initial());

  void onEmailChanged(String value) =>
      emit(state.copyWith(email: state.email(value)));

  void onPasswordChanged(String value) =>
      emit(state.copyWith(password: state.password(value)));

  void onRememberMeChanged(bool? value) =>
      emit(state.copyWith(rememberMe: state.rememberMe(value ?? false)));

  void togglePasswordVisibility() =>
      emit(state.copyWith(isPasswordObscured: !state.isPasswordObscured));

  void reset() => emit(LoginState.initial());

  @override
  Future<Result<dynamic>> performSubmit() {
    return _loginUseCase(state.toDto());
  }
}
