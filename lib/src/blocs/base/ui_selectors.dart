import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'model_form_cubit.dart';
import 'ui_state.dart';

/// Rebuilds only when the value selected from a `UiState<D>` changes.
///
/// Select several values with a record, which compares them one by one:
///
/// ```dart
/// UiSelector<UserCubit, User, (bool, String?)>(
///   selector: (state) => (state.isLoading, state.errorMessage),
///   builder: (context, value) => ...,
/// )
/// ```
class UiSelector<C extends StateStreamable<UiState<D>>, D, T>
    extends BlocSelector<C, UiState<D>, T> {
  /// Creates a [UiSelector].
  const UiSelector({
    super.key,
    super.bloc,
    required super.selector,
    required super.builder,
  });
}

/// Rebuilds only when the value selected from the loaded data changes, and
/// shows [fallback] while there is no data.
///
/// ```dart
/// UiDataSelector<UserCubit, User, String>(
///   selector: (user) => user.name,
///   builder: (context, name) => Text(name),
/// )
/// ```
class UiDataSelector<C extends StateStreamable<UiState<D>>, D, T>
    extends StatelessWidget {
  /// Creates a [UiDataSelector].
  const UiDataSelector({
    super.key,
    this.bloc,
    required this.selector,
    required this.builder,
    this.fallback = const SizedBox.shrink(),
  });

  /// The cubit to use instead of the one in the context.
  final C? bloc;

  /// Picks the value to show.
  final T Function(D data) selector;

  /// Builds the selected value.
  final BlocWidgetBuilder<T> builder;

  /// Shown in every state other than `UiSuccess`.
  final Widget fallback;

  @override
  Widget build(BuildContext context) =>
      // The record tells a selected `null` from missing data.
      BlocSelector<C, UiState<D>, (T,)?>(
        bloc: bloc,
        selector: (state) => switch (state) {
          UiSuccess<D>(:final data) => (selector(data),),
          _ => null,
        },
        builder: (context, selected) =>
            selected == null ? fallback : builder(context, selected.$1),
      );
}

/// What a form input needs to know about its field.
typedef FormFieldView<V> = ({V value, String? error, bool isSubmitting});

/// Rebuilds one input of a [ModelFormCubit] form, and not its siblings.
///
/// ```dart
/// FormFieldSelector<ProfileCubit, Profile, String>(
///   fieldKey: 'name',
///   value: (profile) => profile.name,
///   builder: (context, field) => TextFormField(
///     initialValue: field.value,
///     enabled: !field.isSubmitting,
///     onChanged: context.read<ProfileCubit>().nameChanged,
///     decoration: InputDecoration(errorText: field.error),
///   ),
/// )
/// ```
class FormFieldSelector<
  C extends StateStreamable<ModelFormState<F, Object?>>,
  F,
  V
>
    extends StatelessWidget {
  /// Creates a [FormFieldSelector].
  const FormFieldSelector({
    super.key,
    this.bloc,
    required this.fieldKey,
    required this.value,
    required this.builder,
  });

  /// The cubit to use instead of the one in the context.
  final C? bloc;

  /// The key passed to `updateField`.
  final String fieldKey;

  /// Reads the field from the form's model.
  final V Function(F data) value;

  /// Builds the input.
  final BlocWidgetBuilder<FormFieldView<V>> builder;

  @override
  Widget build(BuildContext context) =>
      BlocSelector<C, ModelFormState<F, Object?>, FormFieldView<V>>(
        bloc: bloc,
        selector: (state) => (
          value: value(state.data),
          error: state.fieldErrors[fieldKey],
          isSubmitting: state.isSubmitting,
        ),
        builder: builder,
      );
}

/// Selects from a `UiState` cubit inside a `build` method.
extension UiStateSelectX on BuildContext {
  /// Whether [C] is loading; rebuilds when that changes.
  bool isUiLoading<C extends StateStreamable<UiState<Object?>>>() =>
      select<C, bool>((cubit) => cubit.state.isLoading);

  /// The value selected from the data of [C], or `null` without data; rebuilds
  /// when it changes.
  T? selectUiData<C extends StateStreamable<UiState<D>>, D, T>(
    T Function(D data) selector,
  ) => select<C, T?>(
    (cubit) => switch (cubit.state) {
      UiSuccess<D>(:final data) => selector(data),
      _ => null,
    },
  );
}
