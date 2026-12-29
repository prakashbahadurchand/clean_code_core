import 'package:clean_code_core/clean_code_core.dart' hide test;
import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

class _Cubit extends PaginatedCubit<int, String> {
  _Cubit(this.total) : super(pageSize: 3, debounceDuration: Duration.zero);

  final int total;
  final requested = <int>[];
  final queries = <String>[];
  bool shouldThrow = false;

  @override
  Future<Result<List<int>>> fetchPageData({
    required int pageKey,
    required int pageSize,
    required String searchQuery,
    String? filter,
    CancelToken? cancelToken,
  }) async {
    requested.add(pageKey);
    queries.add(searchQuery);
    if (shouldThrow) throw const FormatException('bad payload');
    final start = (pageKey - 1) * pageSize;
    return Result.success([
      for (var i = start; i < start + pageSize && i < total; i++) i,
    ]);
  }
}

class _SimpleCubit extends BasePagingCubit<int> {
  _SimpleCubit() : super(pageSize: 2);

  int calls = 0;
  bool shouldThrow = false;

  @override
  Future<Result<List<int>>> fetchPage(int page, int pageSize) async {
    calls++;
    if (shouldThrow) throw const FormatException('bad payload');
    return Result.success(page < 3 ? [page * 2, page * 2 + 1] : [99]);
  }
}

Widget _app(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  Future<void> pumpList(WidgetTester tester, _Cubit cubit) async {
    await tester.pumpWidget(
      _app(
        BlocProvider<_Cubit>.value(
          value: cubit,
          child: PaginatedListView<int, _Cubit, String>(
            itemBuilder: (_, item, _) => Text('item $item'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('list loads every page once and stops at a short one', (
    tester,
  ) async {
    final cubit = _Cubit(7);
    await pumpList(tester, cubit);

    expect(cubit.requested, [1, 2, 3]);
    expect(find.text('item 6'), findsOneWidget);
    expect(cubit.state.totalLoaded, 7);
    await cubit.close();
  });

  testWidgets('clearing the search also clears its text', (tester) async {
    final cubit = _Cubit(1);
    await pumpList(tester, cubit);

    await tester.enterText(find.byType(TextField), 'abc ');
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pumpAndSettle();
    expect(cubit.queries.last, 'abc');
    expect(find.text('abc '), findsOneWidget);

    await tester.tap(find.byIcon(Icons.clear));
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('abc '), findsNothing);
    expect(cubit.queries.last, '');
    await cubit.close();
  });

  test('typing back to the applied query drops the pending search', () async {
    final cubit = _Cubit(1)
      ..onSearchChanged('a')
      ..onSearchChanged('');
    await Future<void>.delayed(const Duration(milliseconds: 5));
    expect(cubit.state.searchQuery, '');
    await cubit.close();
  });

  test('item edits keep the page keys', () async {
    final cubit = _Cubit(9);
    cubit.pagingController.fetchNextPage();
    await pumpEventQueue();
    cubit.pagingController.fetchNextPage();
    await pumpEventQueue();

    cubit
      ..removeItem((item) => item == 4)
      ..insertItem(100)
      ..updateItem((item) => item == 5, 50);
    expect(cubit.currentItems, [100, 0, 1, 2, 3, 50]);

    cubit.pagingController.fetchNextPage();
    await pumpEventQueue();
    expect(cubit.requested, [1, 2, 3]);
    expect(cubit.currentItems, [100, 0, 1, 2, 3, 50, 6, 7, 8]);
    await cubit.close();
  });

  test('a throwing fetch becomes a failure state', () async {
    final cubit = _Cubit(1)..shouldThrow = true;
    await expectLater(cubit.loadPage(1), throwsA(isA<PageLoadException>()));
    expect(cubit.state.hasError, isTrue);
    expect(cubit.state.isEmpty, isFalse);
    await cubit.close();
  });

  testWidgets('PagingListView fills a viewport taller than a page', (
    tester,
  ) async {
    final cubit = _SimpleCubit();
    await tester.pumpWidget(
      _app(
        PagingListView<_SimpleCubit, int>(
          cubit: cubit,
          itemBuilder: (_, item, _) => Text('item $item'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(cubit.calls, 3);
    expect(find.text('item 99'), findsOneWidget);
    await cubit.close();
  });

  testWidgets('PagingListView offers a retry when a later page fails', (
    tester,
  ) async {
    final cubit = _SimpleCubit();
    await cubit.loadNextPage();
    cubit.shouldThrow = true;
    await tester.pumpWidget(
      _app(
        PagingListView<_SimpleCubit, int>(
          cubit: cubit,
          itemBuilder: (_, item, _) => Text('item $item'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(cubit.calls, 2);

    cubit.shouldThrow = false;
    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pumpAndSettle();
    expect(find.text('item 99'), findsOneWidget);
    await cubit.close();
  });
}
