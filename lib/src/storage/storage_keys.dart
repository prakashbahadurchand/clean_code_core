/// Core-owned keys for values that must live in secure storage.
///
/// App-specific keys belong in the consuming app, never here.
abstract final class CleanCodeStorageKeys {
  /// Short-lived bearer token.
  static const String accessToken = 'clean_code_access_token';

  /// Long-lived token used to refresh [accessToken].
  static const String refreshToken = 'clean_code_refresh_token';
}
