import 'package:clean_code_core/clean_code_core.dart';
import 'package:clean_code_core_example/features/auth/domain/usecases/forgot_password_usecase.dart';
import 'package:clean_code_core_example/features/auth/presentation/blocs/forgot_password/forgot_password_state.dart';

@injectable
class ForgotPasswordCubit extends FormCubit<ForgotPasswordState> {
  final ForgotPasswordUseCase _forgotPasswordUseCase;

  ForgotPasswordCubit(this._forgotPasswordUseCase)
    : super(ForgotPasswordState.initial());

  void onEmailChanged(String value) =>
      emit(state.copyWith(email: state.email(value)));

  void reset() => emit(ForgotPasswordState.initial());

  @override
  Future<Result<dynamic>> performSubmit() {
    return _forgotPasswordUseCase(state.toDto());
  }
}
