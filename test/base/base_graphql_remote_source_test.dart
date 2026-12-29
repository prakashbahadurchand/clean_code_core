import 'dart:async';

import 'package:clean_code_core/src/base/base.dart';
import 'package:clean_code_core/src/network/network.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gql_exec/gql_exec.dart';
import 'package:gql_link/gql_link.dart' as gql;

typedef _Json = Map<String, dynamic>;

class _Source extends BaseGraphQLRemoteSource {
  const _Source();

  Future<String> name(Stream<GraphQLPayload<_Json>> payloads) =>
      execute(payloads, _select);

  Stream<String> names(Stream<GraphQLPayload<_Json>> payloads) =>
      watch(payloads, _select);

  static String? _select(_Json data) => data['name'] as String?;
}

GraphQLPayload<_Json> _payload({
  _Json? data,
  List<GraphQLError>? errors,
  Object? exception,
}) => (data: data, errors: errors, exception: exception);

void main() {
  const source = _Source();
  const error = GraphQLError(message: 'Boom', extensions: {'code': 'X'});

  group('execute', () {
    test('selects the data of the first response and cancels', () async {
      var cancelled = false;
      final controller = StreamController<GraphQLPayload<_Json>>(
        onCancel: () => cancelled = true,
      )..add(_payload(data: {'name': 'Ada'}, errors: const []));
      addTearDown(controller.close);

      expect(await source.name(controller.stream), 'Ada');
      expect(cancelled, isTrue);
    });

    test('throws GraphQLRemoteException, even with partial data', () {
      expect(
        source.name(
          Stream.value(_payload(data: {'name': 'Ada'}, errors: [error])),
        ),
        throwsA(
          isA<GraphQLRemoteException>()
              .having((e) => e.message, 'message', 'Boom')
              .having((e) => e.code, 'code', 'X'),
        ),
      );
    });

    test('rethrows the client exception as is', () {
      const exception = gql.ServerException(statusCode: 500);
      expect(
        source.name(Stream.value(_payload(exception: exception))),
        throwsA(same(exception)),
      );
    });

    test('extracts GraphQL errors from a non-2xx response', () {
      const exception = gql.ServerException(
        statusCode: 400,
        parsedResponse: Response(response: {}, errors: [error]),
      );
      for (final payloads in <Stream<GraphQLPayload<_Json>>>[
        Stream.value(_payload(exception: exception)),
        Stream.error(exception),
      ]) {
        expect(
          source.name(payloads),
          throwsA(
            isA<GraphQLRemoteException>()
                .having((e) => e.code, 'code', 'X')
                .having((e) => e.statusCode, 'statusCode', 400),
          ),
        );
      }
    });

    test('throws EmptyDataException when nothing is selected', () {
      for (final payloads in <Stream<GraphQLPayload<_Json>>>[
        const Stream.empty(),
        Stream.value(_payload()),
        Stream.value(_payload(data: {'name': null})),
      ]) {
        expect(source.name(payloads), throwsA(isA<EmptyDataException>()));
      }
    });
  });

  test('execute times out and cancels the request', () async {
    var cancelled = false;
    final silent = StreamController<GraphQLPayload<_Json>>(
      onCancel: () => cancelled = true,
    );
    addTearDown(silent.close);
    final call = source.execute(
      silent.stream,
      (data) => data['name'] as String?,
      timeout: const Duration(milliseconds: 5),
    );
    Object? error;
    try {
      await call;
    } catch (e) {
      error = e;
    }
    expect(FailureMapper.fromError(error!), const TimeoutFailure());
    expect(cancelled, isTrue);
  });

  test('watch keeps emitting after an error', () {
    expect(
      source.names(
        Stream.fromIterable([
          _payload(data: {'name': 'Ada'}),
          _payload(errors: [error]),
          _payload(data: {'name': 'Grace'}),
        ]),
      ),
      emitsInOrder([
        'Ada',
        emitsError(isA<GraphQLRemoteException>()),
        'Grace',
        emitsDone,
      ]),
    );
  });

  test('payloads adapts raw link responses', () async {
    final payload = await Stream.value(
      const Response(response: {}, data: {'name': 'Ada'}, errors: [error]),
    ).payloads.single;
    expect(payload.data, {'name': 'Ada'});
    expect(payload.errors, [error]);
    expect(payload.exception, isNull);
  });
}
