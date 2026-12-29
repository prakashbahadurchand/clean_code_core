import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

/// Adds [safeEmit], which ignores states emitted after `close()`.
mixin SafeEmitMixin<S> on BlocBase<S> {
  /// Emits [newState] unless this is already closed.
  void safeEmit(S newState) {
    // Mixed into cubits, whose `emit` is meant to be called from within.
    // ignore: invalid_use_of_visible_for_testing_member
    if (!isClosed) emit(newState);
  }
}

/// Adds a stream of one-shot [effects] next to the state.
///
/// Effects are not replayed: they are lost when nobody listens.
mixin EffectEmitterMixin<E> on Closable {
  final StreamController<E> _effects = StreamController<E>.broadcast();

  /// One-shot effects; closes together with the cubit or bloc.
  Stream<E> get effects => _effects.stream;

  /// Sends [effect] to the listeners of [effects], unless already closed.
  void emitEffect(E effect) {
    if (!_effects.isClosed) _effects.add(effect);
  }

  @override
  Future<void> close() async {
    unawaited(_effects.close());
    await super.close();
  }
}

/// Lets only the latest of several overlapping requests change the state.
///
/// ```dart
/// final request = beginRequest();
/// final result = await _repository.search(query);
/// if (!isLatestRequest(request)) return;
/// ```
mixin RequestGuardMixin on Closable {
  int _requestId = 0;

  /// Starts a request, making every earlier one stale.
  int beginRequest() => ++_requestId;

  /// Whether [request] is still the latest one and this is not closed.
  bool isLatestRequest(int request) => !isClosed && request == _requestId;
}

/// Adds [runDebounced], e.g. for search fields.
mixin DebouncedActionMixin on Closable {
  Timer? _debounce;

  /// Runs [action] after [duration], unless called again before that.
  void runDebounced(Duration duration, void Function() action) {
    cancelDebounced();
    if (!isClosed) _debounce = Timer(duration, action);
  }

  /// Drops the pending action, if any.
  void cancelDebounced() => _debounce?.cancel();

  @override
  Future<void> close() async {
    cancelDebounced();
    await super.close();
  }
}
