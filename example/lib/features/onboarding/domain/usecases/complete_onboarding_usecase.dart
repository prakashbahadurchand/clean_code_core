import 'package:clean_code_core/clean_code_core.dart';
import 'package:clean_code_core_example/features/onboarding/domain/repositories/onboarding_repository.dart';

@injectable
class CompleteOnboardingUseCase implements UseCase<bool, NoParams> {
  final OnboardingRepository _repository;

  const CompleteOnboardingUseCase(this._repository);

  @override
  FutureResult<bool> call(NoParams params) => _repository.completeOnboarding();
}
