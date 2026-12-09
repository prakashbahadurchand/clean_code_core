import 'package:clean_code_core/clean_code_core.dart';
import 'package:clean_code_core_example/features/onboarding/data/models/onboarding_item_model.dart';

abstract interface class OnboardingRepository {
  List<OnboardingItemModel> getSlides();

  FutureResult<bool> completeOnboarding();
}
