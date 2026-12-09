import 'package:clean_code_core/clean_code_core.dart';
import 'package:clean_code_core_example/features/onboarding/data/datasources/onboarding_local_data_source.dart';
import 'package:clean_code_core_example/features/onboarding/data/models/onboarding_item_model.dart';
import 'package:clean_code_core_example/features/onboarding/domain/repositories/onboarding_repository.dart';

@LazySingleton(as: OnboardingRepository)
class OnboardingRepositoryImpl implements OnboardingRepository {
  final OnboardingLocalDataSource _localDataSource;

  const OnboardingRepositoryImpl(this._localDataSource);

  @override
  List<OnboardingItemModel> getSlides() {
    return _localDataSource.getOnboardingSlides();
  }

  @override
  FutureResult<bool> completeOnboarding() {
    return Result.fromAsync(
      call: () => _localDataSource.setOnboardingCompleted(),
    );
  }
}
