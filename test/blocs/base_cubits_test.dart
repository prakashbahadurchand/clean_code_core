import 'dart:async';

import 'package:clean_code_core/clean_code_core.dart' hide test;
import 'package:flutter_test/flutter_test.dart';

class _UiCubit extends BaseUiCubit<int> {}

class _PagingCubit extends BasePagingCubit<int> {
  _PagingCubit() : super(pageSize: 2);
  final List<Completer<Result<List<int>>>> requests = [];

  @override
  Future<Result<List<int>>> fetchPage(int page, int pageSize) {
    requests.add(Completer());
    return requests.last.future;
  }
}

void main() {
  group('BaseUiCubit', () {
    late _UiCubit cubit;
    setUp(() => cubit = _UiCubit());
    tearDown(() => cubit.close());

    test('executeResult keeps the Failure', () async {
      await cubit.executeResult(
        call: () async => const Result.error(NetworkFailure('Offline')),
      );
      expect(cubit.state, const UiState<int>.failure('Offline'));
      expect(cubit.state.failureOrNull, const NetworkFailure('Offline'));
    });

    test('executeStream emits every result and survives errors', () async {
      final source = StreamController<Result<int>>();
      addTearDown(source.close);
      final states = expectLater(
        cubit.stream,
        emitsInOrder(const [
          UiState<int>.loading(),
          UiState<int>.success(1),
          UiState<int>.failure('Please check your internet connection'),
          UiState<int>.success(2),
        ]),
      );
      cubit.executeStream(call: () => source.stream);
      source
        ..add(const Result.success(1))
        ..addError(const NetworkException())
        ..add(const Result.success(2));
      await states;
    });

    test('executeStream replaces the old stream; close cancels', () async {
      final first = StreamController<Result<int>>();
      final second = StreamController<Result<int>>();
      addTearDown(first.close);
      addTearDown(second.close);
      cubit
        ..executeStream(call: () => first.stream)
        ..executeStream(call: () => second.stream);
      expect(first.hasListener, isFalse);
      expect(second.hasListener, isTrue);
      await cubit.close();
      expect(second.hasListener, isFalse);
    });
  });

  test('BasePagingCubit drops a page superseded by refresh', () async {
    final cubit = _PagingCubit();
    addTearDown(cubit.close);
    final load = cubit.loadNextPage();
    final refresh = cubit.refresh();

    cubit.requests[1].complete(const Result.success([10, 11]));
    await refresh;
    cubit.requests[0].complete(const Result.success([1, 2]));
    await load;

    expect(cubit.state.items, [10, 11]);
    expect(cubit.state.currentPage, 1);
  });
}
