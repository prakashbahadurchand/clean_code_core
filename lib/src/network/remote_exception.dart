import 'package:gql_exec/gql_exec.dart' show GraphQLError;
import 'package:gql_link/gql_link.dart' as gql show ServerException;

import 'exceptions.dart';

/// Thrown when a GraphQL operation reaches the server but yields no usable
/// data.
///
/// Connectivity, timeout and transport problems are not repeated here: they
/// surface as [NetworkException], [AppTimeoutException] or `LinkException`.
sealed class RemoteException extends AppException {
  const RemoteException();
}

/// Thrown when a GraphQL response contains one or more [errors].
final class GraphQLRemoteException extends RemoteException {
  /// Creates a [GraphQLRemoteException] from the response [errors].
  const GraphQLRemoteException(this.errors, {this.statusCode});

  /// Extracts the GraphQL errors a link reported as a `ServerException`, which
  /// happens when they arrive with a non-2xx status. Returns `null` for any
  /// other [error].
  static GraphQLRemoteException? tryParse(Object error) {
    if (error is! gql.ServerException) return null;
    final errors = error.parsedResponse?.errors;
    return errors == null || errors.isEmpty
        ? null
        : GraphQLRemoteException(errors, statusCode: error.statusCode);
  }

  /// Errors exactly as returned by the server.
  final List<GraphQLError> errors;

  /// HTTP status, when the errors arrived with a non-2xx response.
  final int? statusCode;

  /// Message of the first error.
  String get message =>
      errors.isEmpty ? 'GraphQL request failed' : errors.first.message;

  /// `extensions['code']` of the first error, e.g. `UNAUTHENTICATED`.
  String? get code =>
      errors.isEmpty ? null : errors.first.extensions?['code']?.toString();

  @override
  List<Object?> get props => [errors, statusCode];

  @override
  String toString() => 'GraphQLRemoteException: $message (Code: $code)';
}

/// Thrown when an operation succeeds but the selected data is `null`.
final class EmptyDataException extends RemoteException {
  /// Creates an [EmptyDataException].
  const EmptyDataException([this.message = 'No data was returned']);

  /// Description of the missing data.
  final String message;

  @override
  List<Object?> get props => [message];

  @override
  String toString() => 'EmptyDataException: $message';
}
