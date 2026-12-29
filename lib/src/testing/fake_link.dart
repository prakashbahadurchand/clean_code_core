import 'dart:async';

import 'package:gql_exec/gql_exec.dart';
import 'package:gql_link/gql_link.dart';

/// Terminating GraphQL [Link] for tests: answers without a server.
///
/// ```dart
/// final link = FakeLink.data({'user': {'id': '1', 'name': 'Ada'}});
/// final source = UserRemoteSource(link);
/// expect((await source.getUser('1')).name, 'Ada');
/// expect(link.requests.single.variables, {'id': '1'});
/// ```
class FakeLink extends Link {
  /// Answers each request with the stream returned by [respond].
  FakeLink(this.respond);

  /// Answers every request with [data].
  FakeLink.data(Map<String, dynamic> data)
    : this((_) => Stream.value(Response(data: data, response: const {})));

  /// Answers every request with one GraphQL error.
  FakeLink.graphQLError(String message, {String? code})
    : this(
        (_) => Stream.value(
          Response(
            errors: [
              GraphQLError(message: message, extensions: {'code': ?code}),
            ],
            response: const {},
          ),
        ),
      );

  /// Fails every request with [error], e.g. a `ServerException`.
  FakeLink.failure(Object error) : this((_) => Stream.error(error));

  /// Produces the responses to a request.
  final Stream<Response> Function(Request request) respond;

  /// The requests received so far.
  final List<Request> requests = [];

  @override
  Stream<Response> request(Request request, [NextLink? forward]) {
    requests.add(request);
    return respond(request);
  }
}
