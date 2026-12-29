import 'dart:async';

import 'package:gql_exec/gql_exec.dart';
import 'package:gql_link/gql_link.dart';

import 'failure_mapper.dart';

/// Adds the access token to each operation, and refreshes it once it expired.
///
/// Operations rejected at the same time share one refresh and are then sent
/// again with the new token. Place it before the terminating link:
///
/// ```dart
/// Link.from([
///   GraphQLAuthLink(
///     getToken: () => storage.read(CleanCodeStorageKeys.accessToken),
///     refreshToken: authApi.refresh, // Stores and returns the new token.
///     onSessionExpired: authCubit.logout,
///   ),
///   HttpLink('https://api.example.com/graphql'),
/// ])
/// ```
class GraphQLAuthLink extends Link {
  /// Creates a [GraphQLAuthLink].
  GraphQLAuthLink({
    required this.getToken,
    required this.refreshToken,
    this.onSessionExpired,
    this.authErrorCodes = const {'UNAUTHENTICATED', 'TOKEN_EXPIRED'},
    this.scheme = 'Bearer',
  });

  /// Reads the stored access token; `null` when signed out.
  final FutureOr<String?> Function() getToken;

  /// Obtains, stores and returns a new token, or `null` if the server refused.
  ///
  /// Must not send its request through this link, which would wait for itself.
  final Future<String?> Function() refreshToken;

  /// Called once when the refresh is refused. Not called when the refresh
  /// failed because of the network, a timeout or a server error.
  final FutureOr<void> Function()? onSessionExpired;

  /// Values of a GraphQL error's `extensions['code']` meaning the token is no
  /// longer valid. HTTP status 401 always does.
  final Set<String> authErrorCodes;

  /// Prefix of the token in the `Authorization` header.
  final String scheme;

  Future<String?>? _refreshing;

  /// The token whose refresh was refused, so it is not tried again.
  String? _expiredToken;

  @override
  Stream<Response> request(Request request, [NextLink? forward]) async* {
    if (forward == null) {
      throw StateError('GraphQLAuthLink must be followed by another link');
    }
    // A request sent during a refresh would only be rejected.
    await _refreshing?.then<void>((_) {}, onError: (_) {});

    final sent = await getToken();
    await for (final event in _capture(forward(_authorize(request, sent)))) {
      if (!_isRejected(event)) {
        yield* event.toStream();
        continue;
      }

      final String? fresh;
      try {
        fresh = await _freshToken(sent);
      } catch (error, stackTrace) {
        // The session may still be valid, so report why it was not renewed.
        yield* Stream.error(error, stackTrace);
        return;
      }
      if (fresh == null || fresh.isEmpty) {
        yield* event.toStream();
        continue;
      }
      yield* forward(_authorize(request, fresh));
      return;
    }
  }

  /// The token to retry with, or `null` if there is no session to renew.
  Future<String?> _freshToken(String? sent) async {
    final running = _refreshing;
    if (running != null && sent != null) return running;

    // Refreshed, or signed in or out, since the request was sent.
    final current = await getToken();
    if (current != sent || current == null) return current;
    if (current == _expiredToken) return null;
    if (_refreshing != null) return _refreshing;

    final token = await (_refreshing = _refresh().whenComplete(
      () => _refreshing = null,
    ));
    if (token == null || token.isEmpty) {
      _expiredToken = sent;
      // After the refresh, so that it may use this link, e.g. to log out.
      await onSessionExpired?.call();
    }
    return token;
  }

  Future<String?> _refresh() async {
    try {
      return await refreshToken();
    } catch (error) {
      if (isTransientError(error)) rethrow;
      return null;
    }
  }

  Request _authorize(Request request, String? token) =>
      token == null || token.isEmpty
      ? request
      : request.updateContextEntry<HttpLinkHeaders>(
          (entry) => HttpLinkHeaders(
            headers: {...?entry?.headers, 'Authorization': '$scheme $token'},
          ),
        );

  bool _isRejected(_Event event) {
    final (response, error, _) = event;
    if (error is ServerException && error.statusCode == 401) return true;
    final errors = switch (error) {
      null => response?.errors,
      ServerException(:final parsedResponse) => parsedResponse?.errors,
      _ => null,
    };
    return errors?.any(
          (e) => authErrorCodes.contains('${e.extensions?['code']}'),
        ) ??
        false;
  }

  static Stream<_Event> _capture(Stream<Response> source) => source.transform(
    StreamTransformer.fromHandlers(
      handleData: (response, sink) => sink.add((response, null, null)),
      handleError: (error, stackTrace, sink) =>
          sink.add((null, error, stackTrace)),
    ),
  );
}

/// A response, or an error with its stack trace.
typedef _Event = (Response?, Object?, StackTrace?);

extension on _Event {
  Stream<Response> toStream() => switch (this) {
    (final response?, _, _) => Stream.value(response),
    (_, final error, final stackTrace) => Stream.error(error!, stackTrace),
  };
}
