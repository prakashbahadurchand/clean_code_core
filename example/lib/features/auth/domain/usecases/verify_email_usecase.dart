import 'package:clean_code_core/clean_code_core.dart';
import 'package:clean_code_core_example/features/auth/data/models/verify_email_request_model.dart';
import 'package:clean_code_core_example/features/auth/domain/repositories/auth_repository.dart';

@injectable
class VerifyEmailUseCase implements UseCase<bool, VerifyEmailRequestModel> {
  final AuthRepository _repository;

  const VerifyEmailUseCase(this._repository);

  @override
  FutureResult<bool> call(VerifyEmailRequestModel params) =>
      _repository.verifyEmail(params);
}
