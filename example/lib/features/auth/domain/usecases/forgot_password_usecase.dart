import 'package:clean_code_core/clean_code_core.dart';
import 'package:clean_code_core_example/features/auth/data/models/forgot_password_request_model.dart';
import 'package:clean_code_core_example/features/auth/domain/repositories/auth_repository.dart';

@injectable
class ForgotPasswordUseCase
    implements UseCase<String, ForgotPasswordRequestModel> {
  final AuthRepository _repository;

  const ForgotPasswordUseCase(this._repository);

  @override
  FutureResult<String> call(ForgotPasswordRequestModel params) =>
      _repository.forgotPassword(params);
}
