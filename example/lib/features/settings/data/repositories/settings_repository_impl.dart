import 'package:clean_code_core/clean_code_core.dart';
import 'package:clean_code_core_example/features/settings/data/datasources/settings_local_data_source.dart';
import 'package:clean_code_core_example/features/settings/data/models/user_preferences_model.dart';
import 'package:clean_code_core_example/features/settings/domain/repositories/settings_repository.dart';

@LazySingleton(as: SettingsRepository)
class SettingsRepositoryImpl implements SettingsRepository {
  final SettingsLocalDataSource _localDataSource;

  const SettingsRepositoryImpl(this._localDataSource);

  @override
  UserPreferencesModel getPreferences() =>
      _localDataSource.getUserPreferences();

  @override
  FutureResult<bool> setBiometrics(bool value) {
    return Result.fromAsync(
      call: () => _localDataSource.setBiometricsEnabled(value),
    );
  }

  @override
  FutureResult<bool> setNotifications(bool value) {
    return Result.fromAsync(
      call: () => _localDataSource.setNotificationsEnabled(value),
    );
  }

  @override
  FutureResult<bool> setAnalytics(bool value) {
    return Result.fromAsync(
      call: () => _localDataSource.setAnalyticsEnabled(value),
    );
  }

  @override
  FutureResult<bool> setCrashlytics(bool value) {
    return Result.fromAsync(
      call: () => _localDataSource.setCrashlyticsEnabled(value),
    );
  }
}
