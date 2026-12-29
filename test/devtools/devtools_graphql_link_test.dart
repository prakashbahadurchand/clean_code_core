import 'dart:async';

import 'package:clean_code_core/devtools.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gql/language.dart';
import 'package:gql_exec/gql_exec.dart';
import 'package:gql_link/gql_link.dart' show Link, NextLink, ServerException;

void main() {
  final controller = DevtoolsGraphqlController.instance;
  final logger = DevtoolsLogger.instance;

  setUp(() {
    controller
      ..clear()
      ..setPaused(false);
    logger.clear();
  });

  Request request(String document, [Map<String, dynamic> vars = const {}]) =>
      Request(
        operation: Operation(document: parseString(document)),
        variables: vars,
      );

  Stream<Response> run(Request request, Stream<Response> Function() respond) {
    Stream<Response> terminate(Request _, [NextLink? _]) => respond();
    return Link.from([
      DevtoolsGraphqlLink(),
      Link.function(terminate),
    ]).request(request);
  }

  const query = r'query GetUser($token: String) { user { id } }';

  test('passes link errors on to the caller', () async {
    const error = ServerException(statusCode: 503);
    await expectLater(
      run(request(query), () => Stream.error(error)),
      emitsInOrder([emitsError(same(error)), emitsDone]),
    );

    final entry = controller.entries.single;
    expect(entry.hasError, isTrue);
    expect(entry.statusCode, 503);
    expect(entry.inFlight, isFalse);
    expect(entry.isCancelled, isFalse);
    expect(logger.entries.value.single.level, DevtoolsLogLevel.error);
  });

  test('captures a redacted request and its response', () async {
    const response = Response(
      response: {},
      data: {
        'user': {'id': 7, 'accessToken': 's3cret'},
      },
    );
    final result = await run(
      request(query, {'token': 'hunter2', 'id': 1}).withContextEntry(
        const HttpLinkHeaders(headers: {'Authorization': 'Bearer abc'}),
      ),
      () => Stream.value(
        response.withContextEntry(
          const HttpLinkResponseContext(
            statusCode: 200,
            headers: {'x-id': '1', 'set-cookie': 'sid=abc'},
          ),
        ),
      ),
    ).single;
    expect(result.data, same(response.data));

    final entry = controller.entries.single;
    expect(entry.operationName, 'GetUser');
    expect(entry.operationType, 'Query');
    expect(entry.variables, {'token': '***', 'id': 1});
    expect(entry.requestHeaders, {'Authorization': '***'});
    expect(entry.responseHeaders, {'x-id': '1', 'set-cookie': '***'});
    expect(entry.statusCode, 200);
    expect(entry.responseBody, contains('7'));
    expect(entry.responseBody, isNot(contains('s3cret')));
    expect(logger.entries.value.single.message, contains('Query GetUser'));
  });

  test('records GraphQL errors with their code', () async {
    await run(
      request('mutation Save { save }'),
      () => Stream.value(
        const Response(
          response: {},
          errors: [
            GraphQLError(message: 'No', extensions: {'code': 'FORBIDDEN'}),
          ],
        ),
      ),
    ).drain<void>();
    final entry = controller.entries.single;
    expect(entry.operationType, 'Mutation');
    expect(entry.errorMessage, 'No');
    expect(entry.errorCode, 'FORBIDDEN');
  });

  test('marks an operation cancelled before any response', () async {
    final source = StreamController<Response>();
    addTearDown(source.close);
    final sub = run(request(query), () => source.stream).listen((_) {});
    expect(controller.entries.single.inFlight, isTrue);
    await sub.cancel();
    expect(controller.entries.single.isCancelled, isTrue);
    expect(controller.entries.single.inFlight, isFalse);
  });

  test('keeps a subscription live and clears a past error', () async {
    final source = StreamController<Response>();
    final done = run(
      request('subscription OnMessage { message }'),
      () => source.stream,
    ).drain<void>();
    source
      ..add(
        const Response(
          response: {},
          errors: [GraphQLError(message: 'No')],
        ),
      )
      ..add(const Response(response: {}, data: {'message': 'hi'}));
    await pumpEventQueue();

    var entry = controller.entries.single;
    expect(entry.responseCount, 2);
    expect(entry.inFlight, isTrue);
    expect(entry.hasError, isFalse);

    await source.close();
    await done;
    entry = controller.entries.single;
    expect(entry.inFlight, isFalse);
    expect(entry.isCancelled, isFalse);
  });

  test('captures nothing while paused or disabled', () async {
    controller.setPaused(true);
    await run(request(query), () => const Stream.empty()).drain<void>();
    controller.setPaused(false);
    await DevtoolsGraphqlLink(
      enabled: false,
    ).request(request(query), (_) => const Stream.empty()).drain<void>();
    expect(controller.entries, isEmpty);
  });
}
