import 'package:clean_code_core/src/network/graphql_logger_link.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gql/language.dart';
import 'package:gql_exec/gql_exec.dart';
import 'package:gql_link/gql_link.dart';

Request _request([Map<String, dynamic> variables = const {}]) => Request(
  operation: Operation(
    document: parseString('query GetUser { user { id } }'),
    operationName: 'GetUser',
  ),
  variables: variables,
);

void main() {
  late List<String> logs;
  setUp(() => logs = []);

  Stream<Response> run(
    Request request,
    Stream<Response> Function() respond, {
    Set<String> sensitiveKeys = const {},
  }) => Link.from([
    GraphQLLoggerLink(onLog: logs.add, sensitiveKeys: sensitiveKeys),
    Link.function((_, [_]) => respond()),
  ]).request(request);

  test('logs the request and passes the response through untouched', () async {
    const response = Response(response: {}, data: {'token': 'abc', 'id': 7});

    expect(
      await run(_request(), () => Stream.value(response)).single,
      same(response),
    );
    expect(logs, hasLength(2));
    expect(logs.first, contains('Request: GetUser'));
    expect(logs.last, contains('Response: GetUser'));
    expect(logs.last, contains('7'));
    expect(logs.last, isNot(contains('abc')));
  });

  test('redacts nested sensitive variables but keeps the rest', () async {
    final variables = {
      'input': {
        'email': 'a@b.co',
        'newPassword': 'hunter2',
        'otp': 987654,
        'sessions': [
          {'refresh_token': 'r3fr3sh'},
        ],
      },
      'ssn': '078-05',
      'hotpot': 'spicy',
    };
    await run(
      _request(variables),
      () => const Stream.empty(),
      sensitiveKeys: {'SSN'},
    ).drain<void>();

    for (final secret in ['hunter2', '987654', 'r3fr3sh', '078-05']) {
      expect(logs.single, isNot(contains(secret)));
    }
    expect(logs.single, allOf(contains('a@b.co'), contains('spicy')));
    expect((variables['input']! as Map)['newPassword'], 'hunter2');
  });

  test('prints variables that are not JSON-encodable', () async {
    await run(
      _request({'uri': Uri.parse('https://x.dev'), 'password': 'hunter2'}),
      () => const Stream.empty(),
    ).drain<void>();
    expect(logs.single, contains('https://x.dev'));
    expect(logs.single, isNot(contains('hunter2')));
  });

  test('logs GraphQL errors with code and path', () async {
    await run(
      _request(),
      () => Stream.value(
        const Response(
          response: {},
          errors: [
            GraphQLError(
              message: 'Missing',
              path: ['user'],
              extensions: {'code': 'NOT_FOUND'},
            ),
          ],
        ),
      ),
    ).drain<void>();
    expect(
      logs.last,
      allOf(
        contains('Error: GetUser'),
        contains('Missing'),
        contains('NOT_FOUND'),
        contains('path'),
      ),
    );
  });

  test('logs and rethrows link exceptions without the request', () async {
    final error = RequestFormatException(
      request: _request({'password': 'hunter2'}),
      originalException: const FormatException('bad scalar'),
    );
    await expectLater(
      run(_request(), () => Stream.error(error)),
      emitsError(same(error)),
    );
    expect(logs.last, contains('Exception: GetUser'));
    expect(logs.last, contains('bad scalar'));
    expect(logs.last, isNot(contains('hunter2')));
  });

  test('logs status and errors of a ServerException', () async {
    const error = ServerException(
      statusCode: 400,
      parsedResponse: Response(
        response: {},
        errors: [GraphQLError(message: 'Bad query')],
      ),
    );
    await expectLater(
      run(_request(), () => Stream.error(error)),
      emitsError(same(error)),
    );
    expect(logs.last, allOf(contains('status 400'), contains('Bad query')));
  });

  test('enabled: false logs nothing', () async {
    const response = Response(response: {});
    final link = Link.from([
      GraphQLLoggerLink(onLog: logs.add, enabled: false),
      Link.function((_, [_]) => Stream.value(response)),
    ]);
    expect(await link.request(_request()).single, same(response));
    expect(logs, isEmpty);
  });

  test('explains a missing terminating link', () {
    expect(
      () => const GraphQLLoggerLink().request(_request()),
      throwsStateError,
    );
  });
}
