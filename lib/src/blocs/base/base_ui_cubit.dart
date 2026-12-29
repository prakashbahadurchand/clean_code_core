import 'dart:async';

import '../../network/failure_mapper.dart';
import '../../network/failures.dart';
import '../../network/result.dart';
import 'base_cubit.dart';
import 'clean_code_effects.dart';
import 'cubit_mixins.dart';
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
abstract class BaseUiCubit<T> extends BaseCubit<UiState<T>>
    with RequestGuardMixin {
  /// Starts with [initialState], or `UiState.initial()`.
  BaseUiCubit([UiState<T>? initialState])
    : super(initialState ?? UiInitial<T>());

  StreamSubscription<Result<T>>? _subscription;
  FutureOr<void> Function()? _lastAction;

  /// Executes an async [call] returning `Result<T>`, automatically managing
  /// the `UiState` lifecycle transitions.
  ///
  /// - Emits `UiState.loading()` before the call, unless [showLoading] is off.
  /// - On success, emits `UiState.success(data)` and invokes [onSuccess].
  /// - On error, emits `UiState.failure(message)` and invokes [onError].
  ///
  /// When calls overlap, only the latest one changes the state and invokes its
  /// callbacks.
  ///
  /// Set [keepDataOnLoading] for pull-to-refresh: loaded data then stays
  /// visible during the call, and also if it fails. Without an [onError], that
  /// failure is shown as a toast effect.
  Future<void> executeResult({
    required Future<Result<T>> Function() call,
    void Function(T data)? onSuccess,
    void Function(String errorMessage)? onError,
    bool showLoading = true,
    bool keepDataOnLoading = false,
  }) async {
    if (isClosed) return;
    _lastAction = () => executeResult(
      call: call,
      onSuccess: onSuccess,
      onError: onError,
      showLoading: showLoading,
      keepDataOnLoading: keepDataOnLoading,
    );
    final request = beginRequest();
    final keepData = keepDataOnLoading && state.isSuccess;
    if (showLoading && !keepData) safeEmit(UiLoading<T>());

    Result<T> result;
    try {
      result = await call();
    } catch (error) {
      result = Result.error(FailureMapper.fromError(error));
    }
    if (isLatestRequest(request)) {
      _emitResult(result, onSuccess, onError, keepData: keepData);
    }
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
    _lastAction = () =>
        executeStream(call: call, onSuccess: onSuccess, onError: onError);
    beginRequest();
    unawaited(_subscription?.cancel());
    safeEmit(UiLoading<T>());

    _subscription = call().listen(
      (result) => _emitResult(result, onSuccess, onError),
      onError: (Object error) => _emitResult(
        Result.error(FailureMapper.fromError(error)),
        onSuccess,
        onError,
      ),
    );
  }

  /// Repeats the last [executeResult] or [executeStream], if any.
  FutureOr<void> retry() => _lastAction?.call();

  /// Called after every failure, e.g. to emit an effect.
  void onFailure(Failure failure) {}

  void _emitResult(
    Result<T> result,
    void Function(T data)? onSuccess,
    void Function(String errorMessage)? onError, {
    bool keepData = false,
  }) {
    result.when(
      success: (data) {
        safeEmit(UiState.success(data));
        onSuccess?.call(data);
      },
      error: (failure) {
        final msg = failure.errorMessage;
        if (!keepData) {
          safeEmit(UiState.failure(msg, failure));
        } else if (onError == null) {
          emitEffect(ShowToastEffect(msg));
        }
        onError?.call(msg);
        onFailure(failure);
      },
    );
  }

  @override
  Future<void> close() {
    unawaited(_subscription?.cancel());
    return super.close();
  }
}
