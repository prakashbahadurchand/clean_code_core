import 'dart:async';

import 'package:clean_code_core/clean_code_core.dart' hide test;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _Post = ({int id, String title});
typedef _Page = Result<PaginatedResult<_Post>>;

_Post _post(int id, [String title = '']) => (id: id, title: title);

_Page _page(List<_Post> items, {String? cursor, bool more = true}) =>
    Result.success(
      PaginatedResult(
        items: items,
        pageInfo: PagingInfo(hasNextPage: more, endCursor: cursor),
      ),
    );

class _Cubit extends BasePaginatedCubit<_Post> {
  _Cubit(this.pages) : super(pageSize: 2, keyOf: (post) => post.id);

  final List<FutureOr<_Page>> pages;
  final requests = <PageRequest>[];
  final failures = <Failure>[];

  @override
  Future<_Page> fetch(PageRequest request) async {
    requests.add(request);
    return pages.removeAt(0);
  }

  @override
  void onFailure(Failure failure) => failures.add(failure);
}

void main() {
  test('follows cursors until the last page', () async {
    final cubit = _Cubit([
      _page([_post(1), _post(2)], cursor: 'b'),
      _page([_post(3)], cursor: 'c', more: false),
    ]);
    await cubit.loadMore();
    await cubit.loadMore();
    await cubit.loadMore();
    expect(cubit.requests, [
      (page: 1, offset: 0, size: 2, after: null),
      (page: 2, offset: 2, size: 2, after: 'b'),
    ]);
    expect(cubit.items.map((p) => p.id), [1, 2, 3]);
    expect(cubit.state.hasMore, isFalse);
    await cubit.close();
  });

  test('loads one page at a time', () async {
    final pending = Completer<_Page>();
    final cubit = _Cubit([
      _page([_post(1)], cursor: 'a'),
      pending.future,
    ]);
    await cubit.loadMore();
    final load = cubit.loadMore();
    await cubit.loadMore();
    expect(cubit.state.isLoadingMore, isTrue);
    expect(cubit.requests, hasLength(2));
    pending.complete(_page([], more: false));
    await load;
    await cubit.close();
  });

  test('keyOf updates a repeated item in place', () async {
    final cubit = _Cubit([
      _page([_post(1), _post(2, 'old')], cursor: 'b'),
      _page([_post(2, 'new'), _post(3)], cursor: 'c'),
    ]);
    await cubit.loadMore();
    cubit.insertItem(_post(9));
    await cubit.loadMore();
    expect(cubit.items, [_post(9), _post(1), _post(2, 'new'), _post(3)]);
    await cubit.close();
  });

  test('a failed page keeps the items and can be retried', () async {
    final cubit = _Cubit([
      _page([_post(1)], cursor: 'a'),
      const Result.error(NetworkFailure()),
      _page([_post(2)], more: false),
    ]);
    await cubit.loadMore();
    await cubit.loadMore();
    expect(cubit.items, [_post(1)]);
    expect(cubit.state.status.isFailure, isTrue);
    expect(cubit.failures, [const NetworkFailure()]);
    await cubit.loadMore();
    expect(cubit.requests.last.after, 'a');
    expect(cubit.items, [_post(1), _post(2)]);
    await cubit.close();
  });

  test('stops when the server does not advance', () async {
    for (final second in [
      _page([_post(1)], cursor: 'a'),
      _page([_post(1)]),
    ]) {
      final cubit = _Cubit([
        _page([_post(1)], cursor: 'a'),
        second,
      ]);
      await cubit.loadMore();
      await cubit.loadMore();
      expect(cubit.state.hasMore, isFalse);
      await cubit.close();
    }
  });

  test('closing while loading is safe', () async {
    final pending = Completer<_Page>();
    final cubit = _Cubit([pending.future]);
    final load = cubit.loadMore();
    await cubit.close();
    pending.complete(_page([_post(1)]));
    await load;
    expect(cubit.items, isEmpty);
  });

  test('paging models', () {
    expect(
      PagingInfo.fromJson(const {'hasNextPage': true, 'endCursor': 'x'}),
      const PagingInfo(hasNextPage: true, endCursor: 'x'),
    );
    expect(
      PaginatedResult.offset(const [1], pageSize: 2).map((i) => '$i'),
      const PaginatedResult(
        items: ['1'],
        pageInfo: PagingInfo(hasNextPage: false),
      ),
    );
  });

  testWidgets('PagingListView shows a cursor-based cubit', (tester) async {
    final cubit = _Cubit([
      _page([_post(1, 'one')], cursor: 'a'),
      _page([_post(2, 'two')], more: false),
    ]);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PagingListView<_Cubit, _Post>(
            cubit: cubit,
            itemBuilder: (_, post, _) => Text(post.title),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('two'), findsOneWidget);
    await cubit.close();
  });
}
