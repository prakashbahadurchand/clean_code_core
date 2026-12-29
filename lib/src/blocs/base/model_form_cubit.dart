import 'package:equatable/equatable.dart';

import '../../network/failure_mapper.dart';
import '../../network/failures.dart';
import '../../network/result.dart';
import 'base_cubit.dart';
import 'base_form_cubit.dart' show FormStatus;
import 'cubit_mixins.dart';

/// State of a [ModelFormCubit] editing a model [F] and submitting for an [R].
class ModelFormState<F, R> extends Equatable {
  /// Creates a [ModelFormState].
  const ModelFormState({
    required this.data,
    this.status = FormStatus.initial,
    this.isDirty = false,
    this.isValid = false,
    this.touchedFields = const {},
    this.fieldErrors = const {},
    this.failure,
    this.result,
  });

  /// The edited values.
  final F data;

  /// Where the form is in its submission.
  final FormStatus status;

  /// Whether [data] differs from the values last loaded or saved.
  final bool isDirty;

  /// Whether [data] passed validation after the last edit.
  final bool isValid;

  /// Keys of the fields the user has edited or left.
  final Set<String> touchedFields;

  /// Error messages by field key, from validation or from the server.
  final Map<String, String> fieldErrors;

  /// Why the last submission failed; `null` if it did not reach the server.
  final Failure? failure;

  /// What the last successful submission returned.
  final R? result;

  /// Message of [failure], to show above the form.
  String? get formError => failure?.errorMessage;

  /// Whether a submission is running.
  bool get isSubmitting => status.isInProgress;

  /// Whether to enable the submit button.
  bool get canSubmit => isDirty && isValid && !isSubmitting;

  @override
  List<Object?> get props => [
    data,
    status,
    isDirty,
    isValid,
    touchedFields,
    fieldErrors,
    failure,
    result,
  ];
}

/// Base cubit for a form that edits one immutable model, such as a Freezed
/// class. Prefer `FormCubit` when each input is its own `Field`.
///
/// ```dart
/// class ProfileCubit extends ModelFormCubit<Profile, Unit> {
///   ProfileCubit(this._repository, super.initialData);
///   final ProfileRepository _repository;
///
///   void nameChanged(String name) =>
///       updateField('name', state.data.copyWith(name: name));
///
///   @override
///   Map<String, String> validate(Profile data) => {
///     if (data.name.isEmpty) 'name': 'Enter your name',
///   };
///
///   @override
///   Future<Result<Unit>> performSubmit(Profile data) =>
///       _repository.save(data);
/// }
/// ```
abstract class ModelFormCubit<F, R> extends BaseCubit<ModelFormState<F, R>>
    with RequestGuardMixin {
  /// Creates a form that starts with [initialData].
  ///
  /// With [validateOnChange] off, errors only appear on [submit].
  ModelFormCubit(F initialData, {this.validateOnChange = true})
    : _initialData = initialData,
      super(ModelFormState<F, R>(data: initialData));

  final F _initialData;
  late F _savedData = _initialData;

  /// Whether touched fields are validated while editing.
  final bool validateOnChange;

  /// Returns the invalid fields of [data] with their messages.
  Map<String, String> validate(F data) => const {};

  /// Sends the valid [data].
  ///
  /// Fields named in `ValidationFailure.errors` are marked invalid.
  Future<Result<R>> performSubmit(F data);

  /// Called after a successful submission.
  void onSuccess(R result) {}

  /// Called after a failed submission.
  void onFailure(Failure failure) {}

  /// Stores [data], in which the field [key] has changed.
  ///
  /// Clears the error of that field only: errors the server reported for other
  /// fields stay until those are edited.
  void updateField(String key, F data) => _change(key, data);

  /// Marks the field [key] as touched, e.g. when it loses focus.
  void touchField(String key) {
    if (!state.touchedFields.contains(key)) _change(key, state.data);
  }

  void _change(String key, F data) {
    final before = validate(state.data);
    final now = validate(data);
    final touched = {...state.touchedFields, key};
    final errors = {...state.fieldErrors}..remove(key);
    // Another field can become valid too, like a repeated password.
    errors.removeWhere((k, message) => before[k] == message && now[k] == null);
    if (validateOnChange) {
      for (final field in touched) {
        final message = now[field];
        if (message != null) errors[field] = message;
      }
    }
    safeEmit(
      ModelFormState(
        data: data,
        status: state.isSubmitting ? state.status : FormStatus.initial,
        isDirty: data != _savedData,
        isValid: now.isEmpty,
        touchedFields: touched,
        fieldErrors: errors,
        failure: state.failure,
        result: state.result,
      ),
    );
  }

  /// Validates and sends the form. Ignored while a submission is running.
  Future<void> submit() async {
    if (isClosed || state.isSubmitting) return;

    final data = state.data;
    final errors = validate(data);
    if (errors.isNotEmpty) {
      return _emitStatus(FormStatus.failure, errors: errors);
    }

    final request = beginRequest();
    _emitStatus(FormStatus.inProgress);

    Result<R> result;
    try {
      result = await performSubmit(data);
    } catch (error) {
      result = Result.error(FailureMapper.fromError(error));
    }
    if (!isLatestRequest(request)) return;

    result.when(
      success: (value) {
        _savedData = data;
        _emitStatus(FormStatus.success, result: value);
        onSuccess(value);
      },
      error: (failure) {
        _emitStatus(
          FormStatus.failure,
          failure: failure,
          errors: switch (failure) {
            ValidationFailure(:final errors?) => errors,
            _ => const {},
          },
        );
        onFailure(failure);
      },
    );
  }

  /// Restores the initial values and drops a running submission's outcome.
  void reset() {
    beginRequest();
    _savedData = _initialData;
    safeEmit(ModelFormState<F, R>(data: _initialData));
  }

  void _emitStatus(
    FormStatus status, {
    Map<String, String> errors = const {},
    Failure? failure,
    R? result,
  }) => safeEmit(
    ModelFormState(
      data: state.data,
      status: status,
      isDirty: state.data != _savedData,
      isValid: validate(state.data).isEmpty,
      touchedFields: {...state.touchedFields, ...errors.keys},
      fieldErrors: errors,
      failure: failure,
      result: result,
    ),
  );
}
