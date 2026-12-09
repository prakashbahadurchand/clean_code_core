import 'package:clean_code_core/clean_code_core.dart';
import 'package:clean_code_core_example/features/auth/domain/repositories/auth_repository.dart';

@injectable
class LogoutUseCase implements UseCase<void, NoParams> {
  final AuthRepository _repository;

  const LogoutUseCase(this._repository);

  @override
  FutureResult<void> call(NoParams params) => _repository.logout();
}
