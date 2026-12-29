import 'dart:async' as async;
import 'dart:io';

import 'package:clean_code_core/src/network/network.dart';
import 'package:dio/dio.dart' as dio_pkg;
import 'package:dio/dio.dart'
    show DioException, DioExceptionType, RequestOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:gql/language.dart';
import 'package:gql_exec/gql_exec.dart';
import 'package:gql_link/gql_link.dart' as gql;

GraphQLRemoteException _graphQL(String message, [Object? code]) =>
    GraphQLRemoteException([
      GraphQLError(message: message, extensions: {'code': ?code}),
    ]);

void main() {
  group('RemoteException', () {
    test('exposes the first error message and code', () {
      final error = _graphQL('Nope', 'NOT_FOUND');
      expect(error.message, 'Nope');
      expect(error.code, 'NOT_FOUND');
      expect(_graphQL('Nope').code, isNull);
      expect(_graphQL('Nope', 42).code, '42');
    });

    test('tolerates an empty error list', () {
      const error = GraphQLRemoteException([]);
      expect(error.message, 'GraphQL request failed');
      expect(error.code, isNull);
    });
  });

  group('FailureMapper GraphQL errors', () {
    test('maps auth codes to AuthFailure', () {
      for (final code in ['UNAUTHENTICATED', 'unauthorized', 'FORBIDDEN']) {
        expect(
          FailureMapper.fromError(_graphQL('Sign in', code)),
          const AuthFailure('Sign in'),
        );
      }
    });

    test('maps BAD_USER_INPUT to ValidationFailure', () {
      expect(
        FailureMapper.fromError(_graphQL('Bad email', 'BAD_USER_INPUT')),
        const ValidationFailure('Bad email'),
      );
    });

    test('keeps message and code of any other error', () {
      expect(
        FailureMapper.fromError(_graphQL('Missing', 'NOT_FOUND')),
        const ServerFailure('Missing', code: 'NOT_FOUND'),
      );
      expect(
        FailureMapper.fromError(_graphQL('Boom')),
        const ServerFailure('Boom'),
      );
    });

    test('maps EmptyDataException to ServerFailure', () {
      expect(
        FailureMapper.fromError(const EmptyDataException()),
        const ServerFailure('No data was returned'),
      );
    });
  });

  group('FailureMapper transport errors', () {
    test('maps connectivity errors to NetworkFailure', () {
      for (final error in <Object>[
        const NetworkException(),
        const SocketException('offline'),
        const HandshakeException('bad cert'),
        const gql.ServerException(originalException: SocketException('x')),
        gql.ServerException(originalException: Exception('ClientException')),
      ]) {
        expect(FailureMapper.fromError(error), const NetworkFailure());
      }
    });

    test('maps timeouts, bare or wrapped by a link', () {
      for (final error in <Object>[
        async.TimeoutException(null),
        gql.ServerException(originalException: async.TimeoutException(null)),
      ]) {
        expect(FailureMapper.fromError(error), const TimeoutFailure());
      }
      expect(
        FailureMapper.fromError(async.TimeoutException('Too slow')),
        const TimeoutFailure('Too slow'),
      );
    });

    test('maps HTTP status codes', () {
      expect(
        FailureMapper.fromError(const gql.ServerException(statusCode: 401)),
        const AuthFailure(),
      );
      expect(
        FailureMapper.fromError(const gql.ServerException(statusCode: 500)),
        const ServerFailure('Server error (500)'),
      );
    });

    test('prefers GraphQL errors carried by a non-2xx response', () {
      const response = Response(
        response: {},
        errors: [
          GraphQLError(message: 'Bad', extensions: {'code': 'BAD_USER_INPUT'}),
        ],
      );
      expect(
        FailureMapper.fromError(
          const gql.ServerException(statusCode: 400, parsedResponse: response),
        ),
        const ValidationFailure('Bad'),
      );
      expect(
        FailureMapper.fromError(
          const gql.ServerException(statusCode: 403, parsedResponse: response),
        ),
        const AuthFailure('Bad'),
      );
    });

    test('maps a response without data or errors to ServerFailure', () {
      expect(
        FailureMapper.fromError(
          const gql.ServerException(parsedResponse: Response(response: {})),
        ),
        const ServerFailure('Invalid server response'),
      );
    });

    test('unwraps package exceptions wrapped by a link', () {
      expect(
        FailureMapper.fromError(
          const gql.ServerException(
            originalException: AuthException(message: 'Session expired'),
          ),
        ),
        const AuthFailure('Session expired'),
      );
    });

    test('does not report a wrapped programming error as offline', () {
      expect(
        FailureMapper.fromError(
          gql.ServerException(originalException: StateError('bug')),
        ),
        const UnexpectedFailure(),
      );
    });

    test('maps format exceptions without leaking the request', () {
      final failure = FailureMapper.fromError(
        gql.RequestFormatException(
          request: Request(
            operation: Operation(document: parseString('{ me }')),
            variables: const {'password': 'hunter2'},
          ),
        ),
      );
      expect(failure, const ParsingFailure());
      expect(
        FailureMapper.fromError(const gql.ResponseFormatException()),
        const ParsingFailure(),
      );
    });
  });

  group('FailureMapper Dio errors', () {
    final options = RequestOptions(path: '/');
    DioException dio(DioExceptionType type, {Object? error}) =>
        DioException(requestOptions: options, type: type, error: error);
    DioException status(int code, [Object? body]) => DioException(
      requestOptions: options,
      type: DioExceptionType.badResponse,
      response: dio_pkg.Response<Object?>(
        requestOptions: options,
        statusCode: code,
        data: body,
      ),
    );

    test('maps transport errors', () {
      expect(
        FailureMapper.fromError(dio(DioExceptionType.connectionError)),
        const NetworkFailure(),
      );
      expect(
        FailureMapper.fromError(dio(DioExceptionType.receiveTimeout)),
        const TimeoutFailure(),
      );
      expect(
        FailureMapper.fromError(dio(DioExceptionType.cancel)),
        const CancelledFailure(),
      );
      expect(
        FailureMapper.fromError(
          dio(DioExceptionType.unknown, error: const SocketException('x')),
        ),
        const NetworkFailure(),
      );
      expect(
        FailureMapper.fromError(dio(DioExceptionType.unknown)),
        const UnexpectedFailure(),
      );
    });

    test('maps responses, using the body message when present', () {
      expect(FailureMapper.fromError(status(401)), const AuthFailure());
      expect(
        FailureMapper.fromError(status(403, {'message': 'Not yours'})),
        const AuthFailure('Not yours'),
      );
      expect(
        FailureMapper.fromError(status(500, '<html>')),
        const ServerFailure('Server error (500)'),
      );
      expect(
        FailureMapper.fromError(status(409, {'message': 'Taken', 'code': 7})),
        const ServerFailure('Taken', code: '7'),
      );
    });
  });

  test('exceptions compare by value', () {
    final message = ['a'].join();
    expect(
      ServerException(message: message),
      ServerException(message: ['a'].join()),
    );
  });

  test('FailureMapper falls back to UnexpectedFailure', () {
    expect(
      FailureMapper.fromError(const FormatException('odd')),
      const UnexpectedFailure('FormatException: odd'),
    );
  });

  test('Result.fromAsync uses FailureMapper by default', () async {
    final result = await Result.fromAsync<int>(
      call: () async => throw _graphQL('Missing', 'NOT_FOUND'),
    );
    expect(
      result.failureOrNull,
      const ServerFailure('Missing', code: 'NOT_FOUND'),
    );
  });
}
