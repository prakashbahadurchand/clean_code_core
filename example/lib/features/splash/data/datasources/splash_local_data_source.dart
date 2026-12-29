import 'package:clean_code_core_example/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:clean_code_core_example/config/config.dart';
import 'package:clean_code_core_example/features/splash/data/models/splash_init_model.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

@lazySingleton
class SplashLocalDataSource {
  final SharedPreferences _prefs;

  final AuthLocalDataSource _authLocalDataSource;

  const SplashLocalDataSource(this._prefs, this._authLocalDataSource);

  Future<SplashInitModel> checkAppInitialization() async {
    // Artificial slight delay to simulate bootstrap check
    await Future.delayed(const Duration(milliseconds: 600));

    final isOnboardingCompleted =
        _prefs.getBool(AppConstants.keyOnboardingCompleted) ?? false;

    return SplashInitModel(
      isFirstLaunch: !isOnboardingCompleted,
      isOnboardingCompleted: isOnboardingCompleted,
      isAuthenticated: _authLocalDataSource.hasValidSession(),
      appVersion: AppConstants.appVersion,
    );
  }
}
