import 'dart:async';

import 'package:clean_code_core/src/network/network.dart';
import 'package:clean_code_core/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gql/language.dart';
import 'package:gql_exec/gql_exec.dart';
import 'package:gql_link/gql_link.dart' as gql;

final _request = Request(
  operation: Operation(document: parseString('query Me { me { id } }')),
);
const _ok = Response(response: {}, data: {'me': 1});
const _rejected = Response(
  response: {},
  errors: [
    GraphQLError(message: 'x', extensions: {'code': 'UNAUTHENTICATED'}),
  ],
);

String? _auth(Request request) =>
    request.context.entry<HttpLinkHeaders>()?.headers['Authorization'];

void main() {
  String? token;
  var refreshes = 0;
  var expired = 0;
  setUp(() {
    token = 'old';
    refreshes = expired = 0;
  });

  (gql.Link, FakeLink) build(
    Future<String?> Function() refresh, {
    Stream<Response> Function()? reject,
  }) {
    final server = FakeLink(
      (request) => _auth(request) == 'Bearer new'
          ? Stream.value(_ok)
          : (reject ?? () => Stream.value(_rejected))(),
    );
    final link = GraphQLAuthLink(
      getToken: () => token,
      refreshToken: () {
        refreshes++;
        return refresh();
      },
      onSessionExpired: () {
        expired++;
        token = null;
      },
    );
    return (gql.Link.from([link, server]), server);
  }

  Future<String?> succeed() async {
    await pumpEventQueue();
    return token = 'new';
  }

  test('concurrent rejections refresh once and are all replayed', () async {
    final (link, server) = build(succeed);
    final responses = await Future.wait([
      for (var i = 0; i < 5; i++) link.request(_request).single,
    ]);
    expect(responses, everyElement(same(_ok)));
    expect((refreshes, expired), (1, 0));
    expect(server.requests, hasLength(10));
  });

  test('requests sent during a refresh wait for the new token', () async {
    final (link, server) = build(succeed);
    final first = link.request(_request).single;
    while (refreshes == 0) {
      await Future<void>.delayed(Duration.zero);
    }
    await Future.wait([first, link.request(_request).single]);
    expect(server.requests.map(_auth), [
      'Bearer old',
      'Bearer new',
      'Bearer new',
    ]);
  });

  test('HTTP 401 also triggers the refresh', () async {
    final (link, _) = build(
      succeed,
      reject: () => Stream.error(const gql.ServerException(statusCode: 401)),
    );
    expect(await link.request(_request).single, same(_ok));
  });

  test('a refused refresh expires the session once', () async {
    for (final refresh in [
      () async => null,
      () async => throw const gql.ServerException(statusCode: 401),
    ]) {
      token = 'old';
      refreshes = expired = 0;
      final (link, _) = build(refresh);
      final responses = await Future.wait([
        for (var i = 0; i < 3; i++) link.request(_request).single,
      ]);
      expect(responses, everyElement(same(_rejected)));
      expect((refreshes, expired), (1, 1));
    }
  });

  test('a network problem during the refresh keeps the session', () async {
    const offline = NetworkException();
    final (link, _) = build(() async => throw offline);
    await expectLater(link.request(_request), emitsError(same(offline)));
    expect(expired, 0);
    expect(token, 'old');
  });

  test('onSessionExpired may use the same link', () async {
    late final gql.Link link;
    link = gql.Link.from([
      GraphQLAuthLink(
        getToken: () => token,
        refreshToken: () async => null,
        onSessionExpired: () => link.request(_request).drain<void>(),
      ),
      FakeLink((_) => Stream.value(_rejected)),
    ]);
    expect(await link.request(_request).single, same(_rejected));
  });

  test('a failed sign-in is not a reason to refresh', () async {
    token = null;
    final (link, server) = build(succeed);
    expect(await link.request(_request).single, same(_rejected));
    expect(refreshes, 0);
    expect(_auth(server.requests.single), isNull);
  });

  test('other errors pass through', () async {
    const error = gql.ServerException(statusCode: 500);
    final (link, _) = build(succeed, reject: () => Stream.error(error));
    await expectLater(link.request(_request), emitsError(same(error)));
    expect(refreshes, 0);
  });

  test('a subscription goes on after an unrelated error', () async {
    final source = StreamController<Response>();
    final (link, _) = build(succeed, reject: () => source.stream);
    final events = expectLater(
      link.request(_request),
      emitsInOrder([same(_ok), emitsError(isA<StateError>()), same(_ok)]),
    );
    source
      ..add(_ok)
      ..addError(StateError('x'))
      ..add(_ok);
    await events;
    await source.close();
  });
}
