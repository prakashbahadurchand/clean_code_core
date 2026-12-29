import 'package:clean_code_core/clean_code_core.dart';
import 'package:clean_code_core_example/features/auth/data/models/auth_token_model.dart';
import 'package:clean_code_core_example/features/auth/data/models/auth_user_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

@lazySingleton
class AuthLocalDataSource {
  static const String _keyUserId = 'auth_user_id';
  static const String _keyUserEmail = 'auth_user_email';
  static const String _keyUserName = 'auth_user_name';

  final SharedPreferences _prefs;

  /// Holds the tokens, under the keys `AuthInterceptor` reads.
  final SecureStorage _secureStorage;

  AuthLocalDataSource(this._prefs, this._secureStorage);

  Future<void> saveSession({
    required AuthTokenModel token,
    required AuthUserModel user,
  }) async {
    await _secureStorage.write(
      CleanCodeStorageKeys.accessToken,
      token.accessToken,
    );
    await _secureStorage.write(
      CleanCodeStorageKeys.refreshToken,
      token.refreshToken,
    );
    await _prefs.setString(_keyUserId, user.id);
    await _prefs.setString(_keyUserEmail, user.email);
    await _prefs.setString(_keyUserName, user.name);
  }

  /// The cached user marks an active session; it is cleared with the tokens.
  bool hasValidSession() => getCachedUser() != null;

  AuthUserModel? getCachedUser() {
    final id = _prefs.getString(_keyUserId);
    final email = _prefs.getString(_keyUserEmail);
    final name = _prefs.getString(_keyUserName);

    if (id == null || email == null || name == null) return null;

    return AuthUserModel(
      id: id,
      email: email,
      name: name,
      isEmailVerified: true,
      createdAt: DateTime.now(),
    );
  }

  Future<void> clearSession() async {
    await _secureStorage.delete(CleanCodeStorageKeys.accessToken);
    await _secureStorage.delete(CleanCodeStorageKeys.refreshToken);
    await _prefs.remove(_keyUserId);
    await _prefs.remove(_keyUserEmail);
    await _prefs.remove(_keyUserName);
  }
}
