import 'package:dio/dio.dart';

import '../storage/secure_storage.dart';
import '../storage/storage_keys.dart';
import 'failure_mapper.dart';
import 'failures.dart';

/// Queued Dio interceptor that attaches a Bearer token from [SecureStorage]
/// and optionally handles `401` token refresh & retry.
///
/// The session is cleared only when the server rejects it. Being offline or
/// hitting a server error while refreshing or retrying keeps the user signed
/// in and forwards the error.
class AuthInterceptor extends QueuedInterceptor {
  /// Creates an [AuthInterceptor].
  ///
  /// [retryDio] must not use this same interceptor: its queue is blocked until
  /// the retry completes.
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
  /// the failed request is retried once. Requests that failed with an older
  /// token than the stored one are retried without refreshing again.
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
    if (err.response?.statusCode != 401) return handler.next(err);

    final String? token;
    try {
      token = await _freshToken(err);
    } catch (error) {
      if (!_isTransient(error)) await _clearSession();
      return handler.next(err);
    }

    if (token == null || token.isEmpty) {
      await _clearSession();
      return handler.next(err);
    }

    final Response<dynamic> response;
    try {
      response = await _retry(err.requestOptions, token);
    } on DioException catch (retryError) {
      if (retryError.response?.statusCode == 401) await _clearSession();
      return handler.next(retryError);
    }
    handler.resolve(response);
  }

  /// Returns the token to retry with, or `null` if the session is over.
  Future<String?> _freshToken(DioException err) async {
    // A request queued ahead of this one may already have refreshed the token.
    final sent = err.requestOptions.headers['Authorization'];
    final stored = await _secureStorage.read(tokenKey);
    if (sent != null &&
        stored != null &&
        stored.isNotEmpty &&
        sent != 'Bearer $stored') {
      return stored;
    }

    final token = await onRefreshToken?.call(err);
    if (token != null && token.isNotEmpty) {
      await _secureStorage.write(tokenKey, token);
    }
    return token;
  }

  Future<Response<dynamic>> _retry(RequestOptions options, String token) {
    options.headers['Authorization'] = 'Bearer $token';
    // A FormData can be sent only once.
    final Object? data = options.data;
    if (data is FormData) options.data = data.clone();
    return (_retryDio ?? Dio()).fetch<dynamic>(options);
  }

  Future<void> _clearSession() async {
    await _secureStorage.delete(tokenKey);
    await onUnauthorized?.call();
  }

  static bool _isTransient(Object error) {
    if (error is DioException) {
      final status = error.response?.statusCode;
      return status == null || status >= 500;
    }
    final failure = FailureMapper.fromError(error);
    return failure is NetworkFailure || failure is TimeoutFailure;
  }
}
