import 'package:clean_code_core/clean_code_core.dart';
import 'package:clean_code_core_example/features/auth/data/models/reset_password_request_model.dart';
import 'package:clean_code_core_example/features/auth/domain/repositories/auth_repository.dart';

@injectable
class ResetPasswordUseCase implements UseCase<bool, ResetPasswordRequestModel> {
  final AuthRepository _repository;

  const ResetPasswordUseCase(this._repository);

  @override
  FutureResult<bool> call(ResetPasswordRequestModel params) =>
      _repository.resetPassword(params);
}
