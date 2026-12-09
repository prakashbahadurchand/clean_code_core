import 'package:dio/dio.dart';

import '../storage/secure_storage.dart';
import '../storage/storage_keys.dart';

/// Queued Dio interceptor that attaches a Bearer token from [SecureStorage]
/// and optionally handles `401` token refresh & retry.
class AuthInterceptor extends QueuedInterceptor {
  /// Creates an [AuthInterceptor].
  AuthInterceptor(
    this._secureStorage, {
    this.tokenKey = CleanCodeStorageKeys.accessToken,
    this.onRefreshToken,
    this.onUnauthorized,
    Dio? retryDio,
  }) : _retryDio = retryDio;

  final SecureStorage _secureStorage;

  /// Storage key used to read/delete the access token.
  final String tokenKey;

  /// Optional callback invoked on HTTP 401 to obtain a fresh access token.
  /// If it returns a non-empty token, it is persisted to [tokenKey] and
  /// the failed request is retried once.
  final Future<String?> Function(DioException err)? onRefreshToken;

  /// Optional callback invoked when a 401 cannot be refreshed.
  final Future<void> Function()? onUnauthorized;

  final Dio? _retryDio;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _secureStorage.read(tokenKey);
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode == 401) {
      final refreshCallback = onRefreshToken;
      if (refreshCallback != null) {
        try {
          final newToken = await refreshCallback(err);
          if (newToken != null && newToken.isNotEmpty) {
            await _secureStorage.write(tokenKey, newToken);
            final requestOptions = err.requestOptions;
            requestOptions.headers['Authorization'] = 'Bearer $newToken';
            final dio = _retryDio ?? Dio();
            final response = await dio.fetch<dynamic>(requestOptions);
            return handler.resolve(response);
          }
        } catch (_) {
          // Fall through to unauthorized cleanup.
        }
      }
      await _secureStorage.delete(tokenKey);
      if (onUnauthorized != null) {
        await onUnauthorized!();
      }
    }
    handler.next(err);
  }
}
