import 'dart:async' as async;

import 'package:dio/dio.dart' show DioException, DioExceptionType;
import 'package:gql_link/gql_link.dart' as gql;

import 'exceptions.dart' hide TimeoutException;
import 'failures.dart';
import 'remote_exception.dart';
import 'socket_error_stub.dart' if (dart.library.io) 'socket_error_io.dart';

/// Builds the failure for a backend error code from the server's message.
typedef FailureBuilder = Failure Function(String message);

/// Single source of truth for converting thrown errors into a [Failure].
///
/// Used by `Result.fromAsync`, so every repository shares the same rules.
abstract final class FailureMapper {
  /// Maps any thrown [error] to the closest domain [Failure].
  ///
  /// [codes] overrides the failure for specific backend error codes, found in
  /// a GraphQL error's `extensions['code']` or the `code` of a JSON error body.
  static Failure fromError(
    Object error, {
    Map<String, FailureBuilder> codes = const {},
  }) => switch (error) {
    Failure() => error,
    ServerException() => ServerFailure(error.message),
    CacheException() => CacheFailure(error.message),
    NetworkException() => const NetworkFailure(),
    ParsingException() => ParsingFailure(error.message),
    AuthException() => AuthFailure(error.message),
    PermissionDeniedException() => PermissionFailure(
      error.message,
      error.permissionName,
    ),
    FilePickerException() => FilePickerFailure(error.message),
    AppTimeoutException() => TimeoutFailure(error.message),
    CancellationException() => CancelledFailure(error.message),
    ValidationException() => ValidationFailure(error.message, error.errors),
    GraphQLRemoteException() => _fromGraphQL(error, codes),
    EmptyDataException() => ServerFailure(error.message),
    async.TimeoutException(:final message?) => TimeoutFailure(message),
    async.TimeoutException() => const TimeoutFailure(),
    DioException() => _fromDio(error, codes),
    gql.LinkException() => _fromLink(error, codes),
    _ when isSocketError(error) => const NetworkFailure(),
    _ => UnexpectedFailure(error.toString()),
  };

  /// Uses the `message` and `code` of a JSON error body when it has them.
  static Failure _fromDio(
    DioException error,
    Map<String, FailureBuilder> codes,
  ) {
    final response = error.response;
    if (response != null) {
      final status = response.statusCode;
      final body = response.data;
      final (message, code) = switch (body) {
        {'message': final String message, 'code': final Object code} => (
          message,
          '$code',
        ),
        {'message': final String message} => (message, null),
        _ => (null, null),
      };
      final override = codes[code];
      if (override != null) return override(message!);
      if (_isAuthStatus(status)) {
        return message == null ? const AuthFailure() : AuthFailure(message);
      }
      if (body case {
        'errors': final Object errors,
      } when status == 400 || status == 422) {
        final fields = _fieldErrors(errors);
        if (fields != null) {
          return ValidationFailure(message ?? fields.values.first, fields);
        }
      }
      return ServerFailure(
        message ??
            (status == null
                ? 'Invalid server response'
                : 'Server error ($status)'),
        code: code,
      );
    }

    switch (error.type) {
      case DioExceptionType.connectionTimeout ||
          DioExceptionType.sendTimeout ||
          DioExceptionType.receiveTimeout:
        return const TimeoutFailure();
      case DioExceptionType.connectionError || DioExceptionType.badCertificate:
        return const NetworkFailure();
      case DioExceptionType.cancel:
        return const CancelledFailure();
      default:
        final cause = error.error;
        final failure = cause == null ? null : fromError(cause, codes: codes);
        return failure == null || failure is UnexpectedFailure
            ? const UnexpectedFailure()
            : failure;
    }
  }

  static bool _isAuthStatus(int? status) => status == 401 || status == 403;

  static Failure _fromGraphQL(
    GraphQLRemoteException error,
    Map<String, FailureBuilder> codes,
  ) {
    final GraphQLRemoteException(:message, :code) = error;
    final override = codes[code];
    if (override != null) return override(message);
    if (_isAuthStatus(error.statusCode)) return AuthFailure(message);
    return switch (code?.toUpperCase()) {
      'UNAUTHENTICATED' ||
      'UNAUTHORIZED' ||
      'TOKEN_EXPIRED' ||
      'FORBIDDEN' => AuthFailure(message),
      'BAD_USER_INPUT' || 'VALIDATION_ERROR' => ValidationFailure(
        message,
        _graphQLFieldErrors(error),
      ),
      _ => ServerFailure(message, code: code),
    };
  }

  /// Field errors have no standard place, so this checks the common ones.
  static Map<String, String>? _graphQLFieldErrors(
    GraphQLRemoteException error,
  ) {
    final extensions = error.errors.first.extensions;
    for (final key in const ['fieldErrors', 'validationErrors', 'errors']) {
      final fields = _fieldErrors(extensions?[key]);
      if (fields != null) return fields;
    }
    return null;
  }

  /// Reads `{field: message}` or `{field: [message, ...]}`.
  static Map<String, String>? _fieldErrors(Object? json) {
    if (json is! Map) return null;
    final fields = {
      for (final MapEntry(:key, :value) in json.entries)
        if (value case final String message || [final String message, ...])
          '$key': message,
    };
    return fields.isEmpty ? null : fields;
  }

  /// Never falls back to `LinkException.toString()`: it can contain the whole
  /// request, including variables and auth headers.
  static Failure _fromLink(
    gql.LinkException error,
    Map<String, FailureBuilder> codes,
  ) {
    if (error is gql.RequestFormatException ||
        error is gql.ResponseFormatException) {
      return const ParsingFailure();
    }

    final graphQLError = GraphQLRemoteException.tryParse(error);
    if (graphQLError != null) return _fromGraphQL(graphQLError, codes);

    if (error is gql.ServerException) {
      final status = error.statusCode;
      if (_isAuthStatus(status)) return const AuthFailure();
      if (status != null || error.parsedResponse != null) {
        return ServerFailure(
          status == null ? 'Invalid server response' : 'Server error ($status)',
        );
      }
    }

    final cause = error.originalException;
    if (cause != null) {
      final failure = fromError(cause, codes: codes);
      if (failure is! UnexpectedFailure) return failure;
    }
    // Without a response, `gql.ServerException` means the network failed,
    // unless a client wrapped a programming error in it.
    return error is gql.ServerException && cause is! Error
        ? const NetworkFailure()
        : const UnexpectedFailure();
  }
}

/// Whether [error] says nothing about the session, because the server could
/// not be reached or was failing.
bool isTransientError(Object error) {
  final status = switch (error) {
    DioException(:final response) => response?.statusCode,
    gql.ServerException(:final statusCode) => statusCode,
    _ => null,
  };
  if (status != null) return status >= 500;
  if (error is DioException) return true;
  final failure = FailureMapper.fromError(error);
  return failure is NetworkFailure || failure is TimeoutFailure;
}
