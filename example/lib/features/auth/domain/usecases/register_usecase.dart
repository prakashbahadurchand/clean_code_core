import 'package:clean_code_core/clean_code_core.dart';
import 'package:clean_code_core_example/features/auth/data/models/auth_user_model.dart';
import 'package:clean_code_core_example/features/auth/data/models/register_request_model.dart';
import 'package:clean_code_core_example/features/auth/domain/repositories/auth_repository.dart';

@injectable
class RegisterUseCase implements UseCase<AuthUserModel, RegisterRequestModel> {
  final AuthRepository _repository;

  const RegisterUseCase(this._repository);

  @override
  FutureResult<AuthUserModel> call(RegisterRequestModel params) =>
      _repository.register(params);
}
