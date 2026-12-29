import 'package:gql_exec/gql_exec.dart' show GraphQLError, Response;

import '../network/remote_exception.dart';
import 'base_data_source.dart';

/// Client-agnostic view of one GraphQL response.
///
/// Adapting a client (Ferry, graphql, a raw `Link`) means mapping its response
/// stream to this record once per app.
typedef GraphQLPayload<D> = ({
  D? data,
  List<GraphQLError>? errors,
  Object? exception,
});

/// Adapts the responses of a raw `gql` `Link`.
extension GraphQLResponsePayloads on Stream<Response> {
  /// These responses as [GraphQLPayload]s.
  Stream<GraphQLPayload<Map<String, dynamic>>> get payloads => map(
    (response) =>
        (data: response.data, errors: response.errors, exception: null),
  );
}

/// Base for GraphQL data sources: unwraps errors and selects non-null data.
///
/// ```dart
/// class UserRemoteSource extends BaseGraphQLRemoteSource {
///   const UserRemoteSource(this._client);
///   final Client _client;
///
///   Future<UserModel> getUser(String id) => execute(
///     _client.request(GGetUserReq((b) => b..vars.id = id)).payloads,
///     (data) => data.user,
///   );
/// }
/// ```
abstract class BaseGraphQLRemoteSource extends BaseRemoteDataSource {
  /// Creates a [BaseGraphQLRemoteSource].
  const BaseGraphQLRemoteSource();

  /// Runs a one-shot query or mutation, completing with its first response.
  ///
  /// Throws [GraphQLRemoteException] if the server returned errors, whatever
  /// the HTTP status, [EmptyDataException] if there is no response or [select]
  /// returns `null`, and any other client exception as is.
  Future<T> execute<D extends Object, T extends Object>(
    Stream<GraphQLPayload<D>> payloads,
    T? Function(D data) select,
  ) async {
    await for (final data in watch(payloads, select)) {
      return data;
    }
    throw const EmptyDataException();
  }

  /// Watches a query or subscription.
  ///
  /// Emits the errors described in [execute] without closing the stream.
  Stream<T> watch<D extends Object, T extends Object>(
    Stream<GraphQLPayload<D>> payloads,
    T? Function(D data) select,
  ) =>
      payloads.handleError(_rethrow).map((payload) => _unwrap(payload, select));

  static Never _rethrow(Object error, StackTrace stackTrace) =>
      Error.throwWithStackTrace(
        GraphQLRemoteException.tryParse(error) ?? error,
        stackTrace,
      );

  T _unwrap<D extends Object, T extends Object>(
    GraphQLPayload<D> payload,
    T? Function(D data) select,
  ) {
    final (:data, :errors, :exception) = payload;
    if (exception != null) _rethrow(exception, StackTrace.current);
    if (errors != null && errors.isNotEmpty) {
      throw GraphQLRemoteException(errors);
    }
    final selected = data == null ? null : select(data);
    return selected ?? (throw const EmptyDataException());
  }
}
