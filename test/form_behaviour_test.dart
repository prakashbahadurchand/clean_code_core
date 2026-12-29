import 'dart:async';

import 'package:clean_code_core/clean_code_core.dart' hide test;
import 'package:material_ui/material_ui.dart' hide FormState;
import 'package:flutter_test/flutter_test.dart';

class _State with FormMixin implements FormState {
  const _State([this.status = const BlocStatus.initial()]);

  @override
  final BlocStatus status;

  @override
  List<Field<dynamic>> get formFields => const [];

  @override
  _State copyWithStatus(BlocStatus status) => _State(status);

  @override
  _State makeAllDirty() => this;
}

class _Cubit extends FormCubit<_State> {
  _Cubit(this.onSubmit) : super(const _State());

  final Future<Result<dynamic>> Function() onSubmit;
  int calls = 0;

  @override
  Future<Result<dynamic>> performSubmit() {
    calls++;
    return onSubmit();
  }
}

Widget _app(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  test('update can clear a nullable field', () {
    final field = Fields.date(initialValue: DateTime(2026));
    expect(field.update(null).value, isNull);
    expect(field.update(null).hasError, isTrue);
  });

  test('a double tap submits once', () async {
    final done = Completer<Result<dynamic>>();
    final cubit = _Cubit(() => done.future);
    final first = cubit.submit();
    await cubit.submit();
    done.complete(const Result<dynamic>.success(null));
    await first;
    expect(cubit.calls, 1);
    expect(cubit.state.status.isSuccess, isTrue);
    await cubit.close();
  });

  test('a throwing submit ends in failure, not in loading', () async {
    final cubit = _Cubit(() async => throw const FormatException('x'));
    await cubit.submit();
    expect(cubit.state.status.isFailure, isTrue);
    await cubit.close();
  });

  test('validators reject and accept the right edge cases', () {
    expect(Validators.urlRule()('https://'), isNotNull);
    expect(Validators.urlRule()('https://a.co'), isNull);
    expect(Validators.phoneRule()('-------'), isNotNull);
    expect(Validators.phoneRule()('+1 555 123 4567'), isNull);
    expect(Validators.ipAddressRule()('::1'), isNull);
    expect(Validators.ipAddressRule()('1:2'), isNotNull);
    expect(Validators.strongPasswordRule()('Passw0rd_x'), isNull);
    expect(Validators.strongPasswordRule()('Passw0rdx'), isNotNull);
  });

  testWidgets('date picker opens when today is out of range', (tester) async {
    await tester.pumpWidget(
      _app(
        ReactiveDatePicker(
          field: Fields.date(),
          onChanged: (_) {},
          lastDate: DateTime(2010),
        ),
      ),
    );
    await tester.tap(find.byType(InkWell));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(DatePickerDialog), findsOneWidget);
  });

  testWidgets('segmented button reports the newly tapped segment', (
    tester,
  ) async {
    int? selected;
    await tester.pumpWidget(
      _app(
        ReactiveSegmentedButton<int>(
          field: const Field(value: 1),
          multiSelectionEnabled: true,
          segments: const [
            ButtonSegment(value: 1, label: Text('one')),
            ButtonSegment(value: 2, label: Text('two')),
          ],
          onSelectionChanged: (value) => selected = value,
        ),
      ),
    );
    await tester.tap(find.text('two'));
    expect(selected, 2);
  });

  testWidgets('an eight digit pin fits a phone', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _app(
        ReactivePinCodeField(
          field: const Field(value: ''),
          length: 8,
          onChanged: (_) {},
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
