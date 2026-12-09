import 'package:clean_code_core/clean_code_core.dart';
import 'package:clean_code_core_example/features/onboarding/data/models/onboarding_item_model.dart';
import 'package:clean_code_core_example/features/onboarding/domain/repositories/onboarding_repository.dart';

@injectable
class GetOnboardingSlidesUseCase {
  final OnboardingRepository _repository;

  const GetOnboardingSlidesUseCase(this._repository);

  List<OnboardingItemModel> call() => _repository.getSlides();
}
