import 'package:clean_code_core/clean_code_core.dart';
import 'package:clean_code_core_example/features/auth/data/models/change_password_request_model.dart';
import 'package:clean_code_core_example/features/auth/domain/repositories/auth_repository.dart';

@injectable
class ChangePasswordUseCase
    implements UseCase<bool, ChangePasswordRequestModel> {
  final AuthRepository _repository;

  const ChangePasswordUseCase(this._repository);

  @override
  FutureResult<bool> call(ChangePasswordRequestModel params) =>
      _repository.changePassword(params);
}
