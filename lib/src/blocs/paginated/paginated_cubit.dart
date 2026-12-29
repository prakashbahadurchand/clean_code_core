import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import '../../form/bloc_status.dart';
import '../../network/failure_mapper.dart';
import '../../network/failures.dart';
import '../../network/result.dart';
import 'paginated_state.dart';

/// Base enterprise Paginated Cubit that integrates [PagingController] with BLoC state,
/// automated debounce search, dynamic filtering, pull-to-refresh, optimistic item mutations,
/// out-of-order race condition guards, Dio [CancelToken] aborts, and error retries.
abstract class PaginatedCubit<T, F> extends Cubit<PaginatedState<T, F>> {
  final int pageSize;
  final int firstPageKey;
  final Duration debounceDuration;

  late final PagingController<int, T> pagingController;
  Timer? _debounceTimer;
  CancelToken? _currentCancelToken;
  int _activeRequestId = 0;

  PaginatedCubit({
    this.pageSize = 20,
    this.firstPageKey = 1,
    this.debounceDuration = const Duration(milliseconds: 400),
    F? initialFilter,
  }) : super(PaginatedState.initial(initialFilter: initialFilter)) {
    pagingController = PagingController<int, T>(
      getNextPageKey: _nextPageKey,
      fetchPage: (pageKey) => loadPage(pageKey),
    );
  }

  int? _nextPageKey(PagingState<int, T> paging) {
    final keys = paging.keys;
    if (keys.isEmpty) return firstPageKey;
    return state.isLastPage ? null : keys.last + 1;
  }

  /// Abstract contract for subclasses to implement the actual data source call.
  /// Receives an optional [cancelToken] for aborting in-flight HTTP requests.
  Future<Result<List<T>>> fetchPageData({
    required int pageKey,
    required int pageSize,
    required String searchQuery,
    F? filter,
    CancelToken? cancelToken,
  });

  /// All items currently stored in the paging controller.
  List<T> get currentItems => pagingController.value.items;

  /// Triggered whenever the user types in the search field. Automatically debounced.
  void onSearchChanged(String query) {
    // Cancel first: typing back to the applied query must drop the pending one.
    _debounceTimer?.cancel();
    final trimmed = query.trim();
    if (state.searchQuery == trimmed) return;
    _debounceTimer = Timer(debounceDuration, () {
      if (isClosed) return;
      emit(state.copyWith(searchQuery: trimmed, totalLoaded: 0));
      refresh();
    });
  }

  /// Triggered whenever a filter parameter changes (e.g. status, category, date).
  void onFilterChanged(F? filter) {
    if (state.filter == filter) return;
    emit(state.copyWith(filter: filter, totalLoaded: 0));
    refresh();
  }

  /// Clears search query and resets filter to default.
  void resetFilters({F? defaultFilter}) {
    _debounceTimer?.cancel();
    emit(
      state.copyWith(searchQuery: '', filter: defaultFilter, totalLoaded: 0),
    );
    refresh();
  }

  /// Refreshes the paging controller, aborts in-flight requests, and resets to [firstPageKey].
  void refresh() {
    if (isClosed) return;
    _abortInFlightRequest();
    emit(
      state.copyWith(
        status: const BlocStatus.loading(),
        totalLoaded: 0,
        isLastPage: false,
      ),
    );
    pagingController.refresh();
  }

  /// Retries the last failed page request.
  void retry() {
    pagingController.fetchNextPage();
  }

  // ── In-Memory Optimistic UI Mutations ─────────────────────────────────────

  /// Inserts a newly created item into the list without requiring a full network refetch.
  ///
  /// Out-of-range indexes append to the end of the list.
  void insertItem(T item, [int index = 0]) {
    final pages = _copyPages();
    if (pages.isEmpty) {
      return _setPages([
        [item],
      ]);
    }
    var offset = index;
    if (offset >= 0) {
      for (final page in pages) {
        if (offset <= page.length) {
          page.insert(offset, item);
          return _setPages(pages);
        }
        offset -= page.length;
      }
    }
    pages.last.add(item);
    _setPages(pages);
  }

  /// Updates an item in-place matching the [matcher] predicate.
  void updateItem(bool Function(T item) matcher, T updatedItem) {
    final pages = _copyPages();
    for (final page in pages) {
      final index = page.indexWhere(matcher);
      if (index != -1) {
        page[index] = updatedItem;
        return _setPages(pages);
      }
    }
  }

  /// Removes an item in-place matching the [matcher] predicate.
  void removeItem(bool Function(T item) matcher) {
    final pages = _copyPages();
    for (final page in pages) {
      final index = page.indexWhere(matcher);
      if (index != -1) {
        page.removeAt(index);
        return _setPages(pages);
      }
    }
  }

  List<List<T>> _copyPages() => [
    for (final page in pagingController.value.pages) List<T>.of(page),
  ];

  /// Keeps page boundaries and keys intact, so the next page key stays right.
  void _setPages(List<List<T>> pages) {
    if (isClosed) return;
    final current = pagingController.value;
    pagingController.value = current.copyWith(
      pages: pages,
      keys: current.keys.isEmpty ? [firstPageKey] : current.keys,
    );
    emit(state.copyWith(totalLoaded: currentItems.length));
  }

  // ── Page Loading & Concurrency Safety ────────────────────────────────────

  void _abortInFlightRequest() {
    _currentCancelToken?.cancel('Superseded by a new query or refresh action');
    _currentCancelToken = null;
    _activeRequestId++;
  }

  /// Loads the given [pageKey] and emits updated [PaginatedState].
  /// Guarantees out-of-order responses from stale requests are discarded.
  ///
  /// Returns items to [PagingController] which manages its own page/key state.
  /// Only [PaginatedState] (BLoC state) is mutated here for UI tracking.
  Future<List<T>> loadPage(int pageKey) async {
    // Capture current request ID — don't increment here since
    // _abortInFlightRequest() already manages the ID on refresh/search.
    final requestId = _activeRequestId;
    final cancelToken = CancelToken();
    _currentCancelToken = cancelToken;

    Result<List<T>> result;
    try {
      result = await fetchPageData(
        pageKey: pageKey,
        pageSize: pageSize,
        searchQuery: state.searchQuery,
        filter: state.filter,
        cancelToken: cancelToken,
      );
    } catch (error) {
      result = Result.error(FailureMapper.fromError(error));
    }

    // If a newer search query or refresh was triggered, discard this stale response.
    if (requestId != _activeRequestId || isClosed) {
      return [];
    }

    return result.when(
      success: (items) {
        final isLast = items.length < pageSize;

        // Let PagingController manage its own pages/keys internally.
        // We only update our BLoC state for UI tracking purposes.
        final currentTotal = pagingController.value.items.length + items.length;

        if (!isClosed) {
          emit(
            state.copyWith(
              status: const BlocStatus.success(),
              totalLoaded: currentTotal,
              isLastPage: isLast,
            ),
          );
        }
        return items;
      },
      error: (appError) {
        // If the request was cancelled intentionally due to debounce/refresh, do not mark as failure.
        if (cancelToken.isCancelled) return <T>[];

        final errorMsg = appError.errorMessage;
        if (!isClosed) {
          emit(state.copyWith(status: BlocStatus.failure(errorMsg)));
        }
        throw PageLoadException(appError);
      },
    );
  }

  @override
  Future<void> close() {
    _debounceTimer?.cancel();
    _currentCancelToken?.cancel('Cubit disposed');
    pagingController.dispose();
    return super.close();
  }
}

/// Raised by [PaginatedCubit.loadPage] so the paging widgets can show the
/// message of the underlying [failure].
class PageLoadException implements Exception {
  const PageLoadException(this.failure);

  final Failure failure;

  @override
  String toString() => failure.errorMessage;
}
