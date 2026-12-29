import 'package:clean_code_core/src/network/network.dart';
import 'package:dio/dio.dart' as dio;
import 'package:flutter_test/flutter_test.dart';
import 'package:gql_exec/gql_exec.dart';
import 'package:gql_link/gql_link.dart' as gql;

GraphQLError _error(String code, [Map<String, dynamic> more = const {}]) =>
    GraphQLError(message: 'Oops', extensions: {'code': code, ...more});

dio.DioException _dio(int status, Object body) {
  final options = dio.RequestOptions();
  return dio.DioException(
    requestOptions: options,
    response: dio.Response<Object>(
      requestOptions: options,
      statusCode: status,
      data: body,
    ),
  );
}

void main() {
  test('code overrides win, wherever the code comes from', () {
    final errors = [_error('FORBIDDEN')];
    for (final error in <Object>[
      GraphQLRemoteException(errors),
      gql.ServerException(
        statusCode: 401,
        parsedResponse: Response(response: const {}, errors: errors),
      ),
      _dio(403, {'message': 'Oops', 'code': 'FORBIDDEN'}),
    ]) {
      expect(
        FailureMapper.fromError(
          error,
          codes: const {'FORBIDDEN': PermissionFailure.new},
        ),
        const PermissionFailure('Oops'),
      );
      expect(FailureMapper.fromError(error), const AuthFailure('Oops'));
    }
  });

  test('TOKEN_EXPIRED is an AuthFailure', () {
    expect(
      FailureMapper.fromError(
        GraphQLRemoteException([_error('TOKEN_EXPIRED')]),
      ),
      const AuthFailure('Oops'),
    );
  });

  test('field errors reach ValidationFailure', () {
    const fields = {'email': 'Taken', 'name': 'Too short'};
    const json = {
      'email': 'Taken',
      'name': ['Too short', 'Invalid'],
      'ignored': 3,
    };
    for (final key in ['fieldErrors', 'validationErrors', 'errors']) {
      expect(
        FailureMapper.fromError(
          GraphQLRemoteException([
            _error('VALIDATION_ERROR', {key: json}),
          ]),
        ),
        const ValidationFailure('Oops', fields),
      );
    }
    expect(
      FailureMapper.fromError(_dio(422, {'message': 'Oops', 'errors': json})),
      const ValidationFailure('Oops', fields),
    );
    expect(
      FailureMapper.fromError(_dio(422, {'errors': 'nope'})),
      const ServerFailure('Server error (422)'),
    );
  });
}
