import 'package:flutter/foundation.dart';

import '../../form/bloc_status.dart';
import '../../network/failure_mapper.dart';
import '../../network/failures.dart';
import '../../network/result.dart';
import 'base_cubit.dart';
import 'cubit_mixins.dart';

/// Tells whether, and from which cursor, the next page can be loaded.
@immutable
class PagingInfo {
  /// Creates a [PagingInfo].
  const PagingInfo({required this.hasNextPage, this.endCursor});

  /// Reads a Relay-style `pageInfo` object.
  factory PagingInfo.fromJson(Map<String, dynamic> json) => PagingInfo(
    hasNextPage: json['hasNextPage'] as bool? ?? false,
    endCursor: json['endCursor'] as String?,
  );

  /// Whether more pages follow.
  final bool hasNextPage;

  /// Cursor to pass as `after`; `null` for offset-based paging.
  final String? endCursor;

  @override
  bool operator ==(Object other) =>
      other is PagingInfo &&
      other.hasNextPage == hasNextPage &&
      other.endCursor == endCursor;

  @override
  int get hashCode => Object.hash(hasNextPage, endCursor);
}

/// One page of [items].
@immutable
class PaginatedResult<T> {
  /// Creates a page, e.g. from a cursor-based API.
  const PaginatedResult({required this.items, required this.pageInfo});

  /// Creates a page of an offset-based API, where a page shorter than
  /// [pageSize] is the last one.
  PaginatedResult.offset(this.items, {required int pageSize})
    : pageInfo = PagingInfo(hasNextPage: items.length >= pageSize);

  /// The items of this page.
  final List<T> items;

  /// Where this page ends.
  final PagingInfo pageInfo;

  /// Converts the items, e.g. from models to entities.
  PaginatedResult<R> map<R>(R Function(T item) convert) =>
      PaginatedResult(items: items.map(convert).toList(), pageInfo: pageInfo);

  @override
  bool operator ==(Object other) =>
      other is PaginatedResult<T> &&
      other.pageInfo == pageInfo &&
      listEquals(other.items, items);

  @override
  int get hashCode => Object.hash(pageInfo, Object.hashAll(items));
}

/// The page to load: use `after` with cursors, `page` or `offset` without.
///
/// `page` starts at 1, and `after` is `null` for the first page.
typedef PageRequest = ({int page, int offset, int size, String? after});

/// Base cubit for endless lists, cursor- or offset-based.
///
/// Show it with `PagingListView`. For debounced search and filters, use
/// `PaginatedCubit` instead.
///
/// ```dart
/// class PostsCubit extends BasePaginatedCubit<Post> {
///   PostsCubit(this._repository) : super(keyOf: (post) => post.id);
///   final PostRepository _repository;
///
///   @override
///   Future<Result<PaginatedResult<Post>>> fetch(PageRequest request) =>
///       _repository.getPosts(first: request.size, after: request.after);
/// }
/// ```
abstract class BasePaginatedCubit<T> extends BaseCubit<BasePagingState<T>>
    with RequestGuardMixin {
  /// Creates a [BasePaginatedCubit].
  BasePaginatedCubit({this.pageSize = 20, this.keyOf})
    : super(BasePagingState<T>());

  /// Number of items to request per page.
  final int pageSize;

  /// Identifies an item. When set, an item that is already listed is updated
  /// in place instead of being added twice.
  final Object? Function(T item)? keyOf;

  /// Loads one page.
  Future<Result<PaginatedResult<T>>> fetch(PageRequest request);

  /// Loads the next page. Does nothing while a page is loading or when there
  /// are no more. On failure the loaded items stay, so it can be retried.
  Future<void> loadMore() async {
    if (isClosed || state.status.isLoading || !state.hasMore) return;

    final request = beginRequest();
    final page = state.currentPage + 1;
    safeEmit(state.copyWith(status: const BlocStatus.loading()));

    Result<PaginatedResult<T>> result;
    try {
      result = await fetch((
        page: page,
        offset: state.items.length,
        size: pageSize,
        after: state.endCursor,
      ));
    } catch (error) {
      result = Result.error(FailureMapper.fromError(error));
    }
    if (!isLatestRequest(request)) return;

    result.when(
      success: (data) {
        final PagingInfo(:hasNextPage, :endCursor) = data.pageInfo;
        // A server that keeps returning the same position would loop forever.
        final isStuck = endCursor == null
            ? data.items.isEmpty || state.endCursor != null
            : endCursor == state.endCursor;
        safeEmit(
          state.copyWith(
            status: const BlocStatus.success(),
            items: _merge(state.items, data.items),
            currentPage: page,
            isLastPage: !hasNextPage || isStuck,
            endCursor: endCursor,
          ),
        );
      },
      error: (failure) {
        safeEmit(
          state.copyWith(status: BlocStatus.failure(failure.errorMessage)),
        );
        onFailure(failure);
      },
    );
  }

  /// Clears the list and loads the first page again.
  Future<void> refresh() async {
    if (isClosed) return;
    beginRequest();
    safeEmit(BasePagingState<T>());
    await loadMore();
  }

  /// Called after a page failed to load, e.g. to show a toast.
  void onFailure(Failure failure) {}

  /// Optimistically removes items matching [test] predicate.
  void removeItem(bool Function(T item) test) => safeEmit(
    state.copyWith(items: state.items.where((item) => !test(item)).toList()),
  );

  /// Inserts [item] at [index] (default at beginning).
  void insertItem(T item, [int index = 0]) =>
      safeEmit(state.copyWith(items: [...state.items]..insert(index, item)));

  /// All currently loaded items.
  List<T> get items => state.items;

  List<T> _merge(List<T> current, List<T> added) {
    final keyOf = this.keyOf;
    if (keyOf == null) return [...current, ...added];
    // A map keeps the position of a key when its value is replaced.
    return {
      for (final item in current) keyOf(item): item,
      for (final item in added) keyOf(item): item,
    }.values.toList();
  }
}

/// State of a [BasePaginatedCubit].
class BasePagingState<T> {
  final BlocStatus status;
  final List<T> items;
  final int currentPage;
  final bool isLastPage;

  /// Cursor after the last loaded page, for cursor-based APIs.
  final String? endCursor;

  const BasePagingState({
    this.status = const BlocStatus.initial(),
    this.items = const [],
    this.currentPage = 0,
    this.isLastPage = false,
    this.endCursor,
  });

  /// Whether another page can be loaded.
  bool get hasMore => !isLastPage;

  /// Whether a page after the first one is loading.
  bool get isLoadingMore => status.isLoading && currentPage > 0;

  BasePagingState<T> copyWith({
    BlocStatus? status,
    List<T>? items,
    int? currentPage,
    bool? isLastPage,
    String? endCursor,
  }) {
    return BasePagingState<T>(
      status: status ?? this.status,
      items: items ?? this.items,
      currentPage: currentPage ?? this.currentPage,
      isLastPage: isLastPage ?? this.isLastPage,
      endCursor: endCursor ?? this.endCursor,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BasePagingState<T> &&
          status == other.status &&
          currentPage == other.currentPage &&
          isLastPage == other.isLastPage &&
          endCursor == other.endCursor &&
          listEquals(items, other.items);

  @override
  int get hashCode => Object.hash(
    status,
    currentPage,
    isLastPage,
    endCursor,
    Object.hashAll(items),
  );
}
