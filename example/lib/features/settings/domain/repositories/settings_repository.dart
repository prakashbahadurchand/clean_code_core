import 'package:clean_code_core/clean_code_core.dart';
import 'package:clean_code_core_example/features/settings/data/models/user_preferences_model.dart';

abstract interface class SettingsRepository {
  UserPreferencesModel getPreferences();

  FutureResult<bool> setBiometrics(bool value);

  FutureResult<bool> setNotifications(bool value);

  FutureResult<bool> setAnalytics(bool value);

  FutureResult<bool> setCrashlytics(bool value);
}
