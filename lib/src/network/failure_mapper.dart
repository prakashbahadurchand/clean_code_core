import 'dart:async' as async;

import 'package:dio/dio.dart' show DioException, DioExceptionType;
import 'package:gql_link/gql_link.dart' as gql;

import 'exceptions.dart' hide TimeoutException;
import 'failures.dart';
import 'remote_exception.dart';
import 'socket_error_stub.dart' if (dart.library.io) 'socket_error_io.dart';

/// Single source of truth for converting thrown errors into a [Failure].
///
/// Used by `Result.fromAsync`, so every repository shares the same rules.
abstract final class FailureMapper {
  /// Maps any thrown [error] to the closest domain [Failure].
  static Failure fromError(Object error) => switch (error) {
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
    GraphQLRemoteException() => _fromGraphQL(error),
    EmptyDataException() => ServerFailure(error.message),
    async.TimeoutException(:final message?) => TimeoutFailure(message),
    async.TimeoutException() => const TimeoutFailure(),
    DioException() => _fromDio(error),
    gql.LinkException() => _fromLink(error),
    _ when isSocketError(error) => const NetworkFailure(),
    _ => UnexpectedFailure(error.toString()),
  };

  /// Uses the `message` and `code` of a JSON error body when it has them.
  static Failure _fromDio(DioException error) {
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
      if (_isAuthStatus(status)) {
        return message == null ? const AuthFailure() : AuthFailure(message);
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
        final failure = cause == null ? null : fromError(cause);
        return failure == null || failure is UnexpectedFailure
            ? const UnexpectedFailure()
            : failure;
    }
  }

  static bool _isAuthStatus(int? status) => status == 401 || status == 403;

  static Failure _fromGraphQL(GraphQLRemoteException error) =>
      switch (error.code?.toUpperCase()) {
        _ when _isAuthStatus(error.statusCode) => AuthFailure(error.message),
        'UNAUTHENTICATED' ||
        'UNAUTHORIZED' ||
        'FORBIDDEN' => AuthFailure(error.message),
        'BAD_USER_INPUT' => ValidationFailure(error.message),
        _ => ServerFailure(error.message, code: error.code),
      };

  /// Never falls back to `LinkException.toString()`: it can contain the whole
  /// request, including variables and auth headers.
  static Failure _fromLink(gql.LinkException error) {
    if (error is gql.RequestFormatException ||
        error is gql.ResponseFormatException) {
      return const ParsingFailure();
    }

    final graphQLError = GraphQLRemoteException.tryParse(error);
    if (graphQLError != null) return _fromGraphQL(graphQLError);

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
      final failure = fromError(cause);
      if (failure is! UnexpectedFailure) return failure;
    }
    // Without a response, `gql.ServerException` means the network failed,
    // unless a client wrapped a programming error in it.
    return error is gql.ServerException && cause is! Error
        ? const NetworkFailure()
        : const UnexpectedFailure();
  }
}
