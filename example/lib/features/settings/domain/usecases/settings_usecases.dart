import 'package:clean_code_core/clean_code_core.dart';
import 'package:clean_code_core_example/features/settings/data/models/user_preferences_model.dart';
import 'package:clean_code_core_example/features/settings/domain/repositories/settings_repository.dart';

@injectable
class GetPreferencesUseCase {
  final SettingsRepository _repository;

  const GetPreferencesUseCase(this._repository);

  UserPreferencesModel call() => _repository.getPreferences();
}

@injectable
class SetBiometricsUseCase implements UseCase<bool, bool> {
  final SettingsRepository _repository;

  const SetBiometricsUseCase(this._repository);

  @override
  FutureResult<bool> call(bool params) => _repository.setBiometrics(params);
}

@injectable
class SetNotificationsUseCase implements UseCase<bool, bool> {
  final SettingsRepository _repository;

  const SetNotificationsUseCase(this._repository);

  @override
  FutureResult<bool> call(bool params) => _repository.setNotifications(params);
}

@injectable
class SetAnalyticsUseCase implements UseCase<bool, bool> {
  final SettingsRepository _repository;

  const SetAnalyticsUseCase(this._repository);

  @override
  FutureResult<bool> call(bool params) => _repository.setAnalytics(params);
}

@injectable
class SetCrashlyticsUseCase implements UseCase<bool, bool> {
  final SettingsRepository _repository;

  const SetCrashlyticsUseCase(this._repository);

  @override
  FutureResult<bool> call(bool params) => _repository.setCrashlytics(params);
}
