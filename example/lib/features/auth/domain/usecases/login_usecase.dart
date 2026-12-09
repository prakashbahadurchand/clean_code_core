import 'package:clean_code_core/clean_code_core.dart';
import 'package:clean_code_core_example/features/auth/data/models/auth_user_model.dart';
import 'package:clean_code_core_example/features/auth/data/models/login_request_model.dart';
import 'package:clean_code_core_example/features/auth/domain/repositories/auth_repository.dart';

@injectable
class LoginUseCase implements UseCase<AuthUserModel, LoginRequestModel> {
  final AuthRepository _repository;

  const LoginUseCase(this._repository);

  @override
  FutureResult<AuthUserModel> call(LoginRequestModel params) =>
      _repository.login(params);
}
