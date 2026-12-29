import 'dart:async';

import '../../network/failure_mapper.dart';
import '../../network/result.dart';
import 'base_cubit.dart';
import 'ui_state.dart';

/// Enterprise base UI cubit for data-fetching operations.
///
/// Manages `UiState<T>` lifecycle (initial → loading → success/failure)
/// with built-in [Result] integration and side-effect support.
///
/// ### Usage:
/// ```dart
/// @injectable
/// class ProductListCubit extends BaseUiCubit<List<Product>> {
///   final ProductRepository _repo;
///   ProductListCubit(this._repo) { load(); }
///
///   Future<void> load() => executeResult(
///     call: () => _repo.fetchProducts(),
///     onSuccess: (products) {
///       emitEffect(ShowToastEffect('Loaded ${products.length} products'));
///     },
///   );
/// }
/// ```
abstract class BaseUiCubit<T> extends BaseCubit<UiState<T>> {
  BaseUiCubit() : super(const UiState.initial());

  StreamSubscription<Result<T>>? _subscription;

  /// Executes an async [call] returning `Result<T>`, automatically managing
  /// the `UiState` lifecycle transitions.
  ///
  /// - Emits `UiState.loading()` before the call.
  /// - On success, emits `UiState.success(data)` and invokes [onSuccess].
  /// - On error, emits `UiState.failure(message)` and invokes [onError].
  Future<void> executeResult({
    required Future<Result<T>> Function() call,
    void Function(T data)? onSuccess,
    void Function(String errorMessage)? onError,
  }) async {
    safeEmit(const UiState.loading());

    _emitResult(await call(), onSuccess, onError);
  }

  /// Listens to [call] and emits a state for every `Result<T>` it yields.
  ///
  /// Emits `UiState.loading()` first. Replaces the stream of an earlier
  /// [executeStream] and is cancelled when the cubit closes.
  ///
  /// ```dart
  /// void watch() => executeStream(call: _repo.watchProducts);
  /// ```
  void executeStream({
    required Stream<Result<T>> Function() call,
    void Function(T data)? onSuccess,
    void Function(String errorMessage)? onError,
  }) {
    if (isClosed) return;
    unawaited(_subscription?.cancel());
    safeEmit(const UiState.loading());

    _subscription = call().listen(
      (result) => _emitResult(result, onSuccess, onError),
      onError: (Object error) => _emitResult(
        Result.error(FailureMapper.fromError(error)),
        onSuccess,
        onError,
      ),
    );
  }

  void _emitResult(
    Result<T> result,
    void Function(T data)? onSuccess,
    void Function(String errorMessage)? onError,
  ) {
    result.when(
      success: (data) {
        safeEmit(UiState.success(data));
        onSuccess?.call(data);
      },
      error: (failure) {
        final msg = failure.errorMessage;
        safeEmit(UiState.failure(msg, failure));
        onError?.call(msg);
      },
    );
  }

  @override
  Future<void> close() {
    unawaited(_subscription?.cancel());
    return super.close();
  }
}
