import 'dart:async';

import '../network/failure_mapper.dart';
import '../network/failures.dart';
import '../network/result.dart';
import '../typedefs/typedefs.dart';
import 'base_repository.dart';
import 'mapper.dart';

/// Base for repositories that map remote models to domain entities.
///
/// ```dart
/// class UserRepositoryImpl extends BaseRemoteRepository
///     implements UserRepository {
///   const UserRepositoryImpl(this._source);
///   final UserRemoteSource _source;
///
///   @override
///   ResultFuture<User> getUser(String id) =>
///       safeMappedCall(() => _source.getUser(id), const UserMapper());
/// }
/// ```
abstract class BaseRemoteRepository extends BaseRepository {
  /// Creates a [BaseRemoteRepository].
  const BaseRemoteRepository();

  /// Failures for backend error codes, e.g. of a GraphQL error:
  ///
  /// ```dart
  /// @override
  /// Map<String, FailureBuilder> get failureCodes => const {
  ///   'EMAIL_TAKEN': ValidationFailure.new,
  /// };
  /// ```
  Map<String, FailureBuilder> get failureCodes => const {};

  /// Converts a caught [error] into a [Failure].
  ///
  /// Override it when [failureCodes] is not enough.
  Failure mapFailure(Object error, StackTrace stackTrace) =>
      FailureMapper.fromError(error, codes: failureCodes);

  /// Called with every caught [error] and the [failure] it became, e.g. to
  /// report it to Crashlytics or Sentry.
  void onError(Object error, StackTrace stackTrace, Failure failure) {}

  Failure _handle(Object error, StackTrace stackTrace) {
    final failure = mapFailure(error, stackTrace);
    try {
      onError(error, stackTrace, failure);
    } catch (hookError, hookStackTrace) {
      // Broken reporting must not break the call.
      Zone.current.handleUncaughtError(hookError, hookStackTrace);
    }
    return failure;
  }

  @override
  ResultFuture<T> safeCall<T>(Future<T> Function() call) =>
      Result.fromAsync(call: call, onError: _handle);

  /// Runs [call] and maps its model to an entity.
  ResultFuture<E> safeMappedCall<M, E>(
    Future<M> Function() call,
    Mapper<M, E> mapper,
  ) => safeCall(() async => mapper.toEntity(await call()));

  /// Runs [call] and maps each of its models to an entity.
  ResultFuture<List<E>> safeMappedListCall<M, E>(
    Future<Iterable<M>> Function() call,
    Mapper<M, E> mapper,
  ) => safeMappedCall(call, mapper.list);

  /// Maps each model emitted by [call] to an entity.
  ///
  /// Errors become [Result.error] events, so the stream itself never fails and
  /// keeps emitting afterwards. Pass `mapper.list` for a stream of lists.
  ResultStream<E> safeMappedStream<M, E>(
    Stream<M> Function() call,
    Mapper<M, E> mapper,
  ) {
    Result<E> toError(Object error, StackTrace stackTrace) =>
        Result.error(_handle(error, stackTrace));

    final transformer = StreamTransformer<M, Result<E>>.fromHandlers(
      handleData: (model, sink) {
        try {
          sink.add(Result.success(mapper.toEntity(model)));
        } catch (error, stackTrace) {
          sink.add(toError(error, stackTrace));
        }
      },
      handleError: (error, stackTrace, sink) =>
          sink.add(toError(error, stackTrace)),
    );

    try {
      // `bind`, unlike `Stream.transform`, accepts a stream of a subtype of
      // [M], such as a `Stream<List<X>>` where [M] is `Iterable<X>`.
      return transformer.bind(call());
    } catch (error, stackTrace) {
      return Stream.value(toError(error, stackTrace));
    }
  }
}
