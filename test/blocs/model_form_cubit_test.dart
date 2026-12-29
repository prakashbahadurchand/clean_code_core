import 'dart:async';

import 'package:clean_code_core/clean_code_core.dart' hide test;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _SignUp = ({String email, String password, String repeat});

const _empty = (email: '', password: '', repeat: '');
const _filled = (email: 'a@b.co', password: 'pw', repeat: 'pw');

class _Cubit extends ModelFormCubit<_SignUp, int> {
  _Cubit([super.initialData = _empty]);

  Future<Result<int>> Function() respond = () async => const Result.success(7);
  int calls = 0;
  int? succeeded;

  void email(String v) => updateField('email', (
    email: v,
    password: state.data.password,
    repeat: state.data.repeat,
  ));
  void password(String v) => updateField('password', (
    email: state.data.email,
    password: v,
    repeat: state.data.repeat,
  ));
  void repeat(String v) => updateField('repeat', (
    email: state.data.email,
    password: state.data.password,
    repeat: v,
  ));

  @override
  Map<String, String> validate(_SignUp data) => {
    if (data.email.isEmpty) 'email': 'Required',
    if (data.password.isEmpty) 'password': 'Required',
    if (data.repeat != data.password) 'repeat': 'Different',
  };

  @override
  Future<Result<int>> performSubmit(_SignUp data) {
    calls++;
    return respond();
  }

  @override
  void onSuccess(int result) => succeeded = result;
}

void main() {
  late _Cubit cubit;
  setUp(() => cubit = _Cubit());
  tearDown(() => cubit.close());

  test('tracks dirty and touched fields, validating only those', () {
    cubit.email('a');
    expect(cubit.state.isDirty, isTrue);
    expect(cubit.state.touchedFields, {'email'});
    expect(cubit.state.fieldErrors, isEmpty);
    expect(cubit.state.canSubmit, isFalse);

    cubit
      ..touchField('password')
      ..email('');
    expect(cubit.state.isDirty, isFalse);
    expect(cubit.state.fieldErrors, {
      'email': 'Required',
      'password': 'Required',
    });
  });

  test('an edit can fix a dependent field', () {
    cubit
      ..password('pw')
      ..repeat('p');
    expect(cubit.state.fieldErrors, {'repeat': 'Different'});
    cubit.password('p');
    expect(cubit.state.fieldErrors, isEmpty);
  });

  test('an invalid form is not sent', () async {
    await cubit.submit();
    expect(cubit.calls, 0);
    expect(cubit.state.status, FormStatus.failure);
    expect(cubit.state.fieldErrors.keys, ['email', 'password']);
    expect(cubit.state.formError, isNull);
  });

  test('submits once, then is clean', () async {
    final pending = Completer<Result<int>>();
    cubit
      ..email('a@b.co')
      ..password('pw')
      ..repeat('pw')
      ..respond = () => pending.future;
    expect(cubit.state.canSubmit, isTrue);
    final run = cubit.submit();
    await cubit.submit();
    expect(cubit.state.isSubmitting, isTrue);
    expect(cubit.state.canSubmit, isFalse);
    pending.complete(const Result.success(7));
    await run;
    expect((cubit.calls, cubit.succeeded, cubit.state.result), (1, 7, 7));
    expect(cubit.state.isDirty, isFalse);
  });

  test('server errors stay on their field until it is edited', () async {
    final form = _Cubit(_filled)
      ..respond = () async => const Result.error(
        ValidationFailure('Invalid', {'email': 'Taken', 'password': 'Weak'}),
      );
    await form.submit();
    expect(form.state.formError, 'Invalid');
    expect(form.state.fieldErrors, {'email': 'Taken', 'password': 'Weak'});
    form.email('c@d.co');
    expect(form.state.fieldErrors, {'password': 'Weak'});
    expect(form.state.canSubmit, isTrue);
    await form.close();
  });

  test('a thrown error ends the submission', () async {
    final form = _Cubit(_filled)
      ..respond = () => throw const NetworkException();
    await form.submit();
    expect(form.state.failure, const NetworkFailure());
    expect(form.state.isSubmitting, isFalse);
    await form.close();
  });

  test('reset restores the start and drops a running submission', () async {
    final pending = Completer<Result<int>>();
    final form = _Cubit(_filled)
      ..email('x')
      ..respond = () => pending.future;
    final run = form.submit();
    form.reset();
    pending.complete(const Result.success(1));
    await run;
    expect(form.state, const ModelFormState<_SignUp, int>(data: _filled));
    expect(form.succeeded, isNull);
    await form.close();
  });

  testWidgets('typing in one field does not rebuild the other', (tester) async {
    final form = _Cubit();
    final builds = {'email': 0, 'password': 0};
    Widget field(String key, String Function(_SignUp data) value) =>
        FormFieldSelector<_Cubit, _SignUp, String>(
          bloc: form,
          fieldKey: key,
          value: value,
          builder: (_, field) {
            builds[key] = builds[key]! + 1;
            return Text('$key ${field.value} ${field.error}');
          },
        );
    await tester.pumpWidget(
      MaterialApp(
        home: Column(
          children: [
            field('email', (data) => data.email),
            field('password', (data) => data.password),
          ],
        ),
      ),
    );
    form.email('a');
    await tester.pump();
    expect(builds, {'email': 2, 'password': 1});
    form.touchField('password');
    await tester.pumpAndSettle();
    expect(find.text('password  Required'), findsOneWidget);
    expect(builds, {'email': 2, 'password': 2});
    await form.close();
  });
}
