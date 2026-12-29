import '../../network/result.dart';
import 'base_paginated_cubit.dart';

/// Lightweight page-number based cubit for simple pagination use cases.
///
/// For cursors, use [BasePaginatedCubit]. For advanced pagination with
/// `PagingController`, debounce search, filters, optimistic mutations, and
/// cancel tokens, use `PaginatedCubit`.
///
/// ### Usage:
/// ```dart
/// @injectable
/// class UserListCubit extends BasePagingCubit<User> {
///   final UserRepository _repo;
///   UserListCubit(this._repo) : super(pageSize: 20);
///
///   @override
///   Future<Result<List<User>>> fetchPage(int page, int pageSize) {
///     return _repo.getUsers(page: page, limit: pageSize);
///   }
/// }
/// ```
abstract class BasePagingCubit<T> extends BasePaginatedCubit<T> {
  BasePagingCubit({super.pageSize, super.keyOf});

  /// Subclasses implement the actual data-fetching logic.
  Future<Result<List<T>>> fetchPage(int page, int pageSize);

  @override
  Future<Result<PaginatedResult<T>>> fetch(PageRequest request) async {
    final result = await fetchPage(request.page, request.size);
    return result.map(
      (items) => PaginatedResult.offset(items, pageSize: request.size),
    );
  }

  /// Loads the next page of data.
  Future<void> loadNextPage() => super.loadMore();

  // Keeps overrides of [loadNextPage] in effect.
  @override
  Future<void> loadMore() => loadNextPage();

  /// All currently loaded items.
  List<T> get currentItems => state.items;
}
