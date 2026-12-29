import 'dart:async';

import 'package:clean_code_core/clean_code_core.dart' hide test;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _User = ({String name, int age});

class _Cubit extends BaseUiCubit<_User> with DebouncedActionMixin {
  _Cubit([super.initialState]);
  final failures = <Failure>[];

  @override
  void onFailure(Failure failure) => failures.add(failure);
}

class _Bloc extends BaseBloc<int, UiState<int>> {
  _Bloc() : super(const UiState.initial()) {
    on<int>(
      (_, emit) => handleResult<int>(
        call: () async => throw const NetworkException(),
        emit: emit,
        builder: (state) => state,
      ),
    );
  }
}

const _ada = (name: 'Ada', age: 36);
const _offline = Result<_User>.error(NetworkFailure('Offline'));

void main() {
  late _Cubit cubit;
  setUp(() => cubit = _Cubit());
  tearDown(() => cubit.close());

  Future<void> load(_User user) =>
      cubit.executeResult(call: () async => Result.success(user));

  group('BaseUiCubit', () {
    test('starts initial, or with the given state', () async {
      expect(cubit.state, const UiState<_User>.initial());
      expect(const UiState<_User>.initial() == cubit.state, isTrue);
      expect(cubit.state == const UiState<_User>.initial(), isTrue);
      final cached = _Cubit(const UiState.success(_ada));
      expect(cached.state.dataOrNull, _ada);
      await cached.close();
    });

    test('ignores a stale response and its callbacks', () async {
      final slow = Completer<Result<_User>>();
      var called = false;
      final first = cubit.executeResult(
        call: () => slow.future,
        onSuccess: (_) => called = true,
      );
      await load(_ada);
      slow.complete(const Result.success((name: 'Old', age: 1)));
      await first;
      expect(cubit.state.dataOrNull, _ada);
      expect(called, isFalse);
    });

    test('does not emit after close', () async {
      final pending = Completer<Result<_User>>();
      final run = cubit.executeResult(call: () => pending.future);
      await cubit.close();
      pending.complete(const Result.success(_ada));
      await run;
      await load(_ada);
      expect(cubit.state.isLoading, isTrue);
    });

    test('turns a thrown error into a failure', () async {
      await cubit.executeResult(call: () => throw const NetworkException());
      expect(cubit.state.failureOrNull, const NetworkFailure());
      expect(cubit.failures, [const NetworkFailure()]);
    });

    test('retry repeats the last call', () async {
      await cubit.retry();
      expect(cubit.state.isInitial, isTrue);
      final results = [_offline, const Result.success(_ada)];
      await cubit.executeResult(call: () async => results.removeAt(0));
      expect(cubit.state.errorMessage, 'Offline');
      await cubit.retry();
      expect(cubit.state.dataOrNull, _ada);
    });

    test('keepDataOnLoading keeps data during and after a failure', () async {
      await load(_ada);
      final states = <UiState<_User>>[];
      final effects = <CleanCodeEffect>[];
      cubit.stream.listen(states.add);
      cubit.effects.listen(effects.add);
      await cubit.executeResult(
        call: () async => _offline,
        keepDataOnLoading: true,
      );
      await pumpEventQueue();
      expect(states, isEmpty);
      expect(effects.single, isA<ShowToastEffect>());
      expect(cubit.failures, hasLength(1));
    });

    test('keepDataOnLoading without data shows loading', () async {
      final run = cubit.executeResult(
        call: () async => _offline,
        keepDataOnLoading: true,
      );
      expect(cubit.state.isLoading, isTrue);
      await run;
      expect(cubit.state.isFailure, isTrue);
    });

    test('close ends the effects and drops debounced actions', () async {
      var runs = 0;
      cubit
        ..runDebounced(Duration.zero, () => runs++)
        ..runDebounced(Duration.zero, () => runs++);
      await Future<void>.delayed(const Duration(milliseconds: 5));
      expect(runs, 1);

      cubit.runDebounced(Duration.zero, () => runs++);
      final done = expectLater(cubit.effects, emitsDone);
      await cubit.close();
      await done;
      cubit
        ..emitEffect(const HapticEffect())
        ..runDebounced(Duration.zero, () => runs++);
      await Future<void>.delayed(const Duration(milliseconds: 5));
      expect(runs, 1);
    });
  });

  test('BaseBloc.handleResult turns a thrown error into a failure', () async {
    final bloc = _Bloc()..add(1);
    await expectLater(
      bloc.stream,
      emitsInOrder([
        const UiState<int>.loading(),
        isA<UiState<int>>().having((s) => s.isFailure, 'isFailure', isTrue),
      ]),
    );
    await bloc.close();
  });

  group('widgets', () {
    Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BlocProvider<_Cubit>.value(value: cubit, child: child),
        ),
      ),
    );

    testWidgets('selectors rebuild only for their own value', (tester) async {
      cubit = _Cubit();
      var names = 0;
      var records = 0;
      await pump(
        tester,
        Column(
          children: [
            UiDataSelector<_Cubit, _User, String>(
              selector: (user) => user.name,
              fallback: const Text('none'),
              builder: (_, name) {
                names++;
                return Text(name);
              },
            ),
            UiSelector<_Cubit, _User, (bool, String?)>(
              selector: (state) => (state.isLoading, state.dataOrNull?.name),
              builder: (_, value) {
                records++;
                return Text('loading: ${value.$1}');
              },
            ),
          ],
        ),
      );
      expect(find.text('none'), findsOneWidget);
      cubit.safeEmit(const UiState.success(_ada));
      await tester.pump();
      cubit.safeEmit(const UiState.success((name: 'Ada', age: 37)));
      await tester.pump();
      expect(find.text('Ada'), findsOneWidget);
      expect((names, records), (1, 2));
    });

    testWidgets('context extensions rebuild only for their value', (
      tester,
    ) async {
      cubit = _Cubit(const UiState.success(_ada));
      var builds = 0;
      await pump(
        tester,
        Builder(
          builder: (context) {
            builds++;
            final loading = context.isUiLoading<_Cubit>();
            final name = context.selectUiData<_Cubit, _User, String>(
              (user) => user.name,
            );
            return Text('$name $loading');
          },
        ),
      );
      cubit.safeEmit(const UiState.success((name: 'Ada', age: 37)));
      await tester.pumpAndSettle();
      expect(builds, 1);
      cubit.safeEmit(const UiState.loading());
      await tester.pumpAndSettle();
      expect(find.text('null true'), findsOneWidget);
    });

    testWidgets('UiStateBuilder offers a retry', (tester) async {
      cubit = _Cubit();
      final results = [_offline, const Result.success(_ada)];
      await cubit.executeResult(call: () async => results.removeAt(0));
      await pump(
        tester,
        UiStateBuilder<_Cubit, _User>(
          onRetry: cubit.retry,
          onSuccess: (_, user) => Text(user.name),
        ),
      );
      expect(find.text('Offline'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Ada'), findsOneWidget);
    });

    testWidgets('dialog effects are shown by default', (tester) async {
      cubit = _Cubit();
      await pump(
        tester,
        CleanCodeEffectListener.fromCubit(
          cubit: cubit,
          child: const SizedBox(),
        ),
      );
      cubit.emitEffect(const ShowDialogEffect(title: 'Hi', message: 'There'));
      await tester.pumpAndSettle();
      expect(find.text('There'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('There'), findsNothing);
    });
  });
}
