import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../widgets/app_error_view.dart';
import 'ui_state.dart';

/// A reactive widget that listens to a [StateStreamable] emitting [UiState<T>]
/// and automatically builds the corresponding UI for initial, loading, success, and failure states.
///
/// ### Usage:
/// ```dart
/// UiStateBuilder<ProductListCubit, List<Product>>(
///   bloc: productListCubit,
///   onSuccess: (context, products) => ListView.builder(...),
///   onLoading: (context) => const Center(child: CircularProgressIndicator()),
///   onRetry: productListCubit.retry,
/// )
/// ```
class UiStateBuilder<B extends StateStreamable<UiState<T>>, T>
    extends StatelessWidget {
  final B? bloc;
  final Widget Function(BuildContext context, T data) onSuccess;
  final Widget Function(BuildContext context)? onLoading;
  final Widget Function(BuildContext context, String message)? onFailure;

  /// Adds a retry button to the default failure view, e.g. `cubit.retry`.
  final VoidCallback? onRetry;
  final Widget Function(BuildContext context)? onInitial;
  final Widget Function(BuildContext context, String? message)? onEmpty;
  final bool Function(T data)? isEmpty;

  const UiStateBuilder({
    super.key,
    this.bloc,
    required this.onSuccess,
    this.onLoading,
    this.onFailure,
    this.onRetry,
    this.onInitial,
    this.onEmpty,
    this.isEmpty,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<B, UiState<T>>(
      bloc: bloc,
      builder: (context, state) {
        return switch (state) {
          UiInitial<T>() => onInitial?.call(context) ?? const SizedBox.shrink(),
          UiLoading<T>() =>
            onLoading?.call(context) ??
                const Center(child: CircularProgressIndicator()),
          UiFailure<T>(:final message) =>
            onFailure?.call(context, message) ??
                AppErrorView(message: message, onRetry: onRetry),
          UiSuccess<T>(:final data) => _buildSuccess(context, data),
        };
      },
    );
  }

  Widget _buildSuccess(BuildContext context, T data) {
    if (isEmpty != null && isEmpty!(data)) {
      return onEmpty?.call(context, null) ??
          const Center(child: Text('No data available'));
    }
    if (data is Iterable && data.isEmpty) {
      return onEmpty?.call(context, null) ??
          const Center(child: Text('No items found'));
    }
    return onSuccess(context, data);
  }
}
