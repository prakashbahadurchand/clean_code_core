import 'package:clean_code_core/clean_code_core.dart';
import 'package:clean_code_core_example/features/onboarding/domain/usecases/complete_onboarding_usecase.dart';
import 'package:clean_code_core_example/features/onboarding/domain/usecases/get_onboarding_slides_usecase.dart';
import 'package:clean_code_core_example/features/onboarding/presentation/blocs/onboarding_state.dart';

@injectable
class OnboardingCubit extends BaseCubit<OnboardingState> {
  final GetOnboardingSlidesUseCase _getSlidesUseCase;
  final CompleteOnboardingUseCase _completeOnboardingUseCase;

  OnboardingCubit(this._getSlidesUseCase, this._completeOnboardingUseCase)
    : super(const OnboardingState());

  @postConstruct
  void init() {
    final slides = _getSlidesUseCase();
    safeEmit(state.copyWith(slides: slides));
  }

  void onPageChanged(int index) {
    if (state.currentIndex != index) {
      safeEmit(state.copyWith(currentIndex: index));
    }
  }

  Future<void> completeOnboarding() async {
    final result = await _completeOnboardingUseCase(const NoParams());
    result.when(
      success: (_) {
        safeEmit(state.copyWith(isCompleted: true));
      },
      error: (_) {
        safeEmit(state.copyWith(isCompleted: true));
      },
    );
  }
}
