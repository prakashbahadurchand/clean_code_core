import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'base_paginated_cubit.dart';

/// A reactive list view widget for [BasePaginatedCubit].
///
/// Automatically handles scroll pagination, loading spinners, empty states, and errors.
class PagingListView<C extends BasePaginatedCubit<T>, T>
    extends StatefulWidget {
  final C? cubit;
  final Widget Function(BuildContext context, T item, int index) itemBuilder;
  final EdgeInsetsGeometry padding;
  final Widget? emptyWidget;
  final Widget? separator;

  const PagingListView({
    super.key,
    this.cubit,
    required this.itemBuilder,
    this.padding = EdgeInsets.zero,
    this.emptyWidget,
    this.separator,
  });

  @override
  State<PagingListView<C, T>> createState() => _PagingListViewState<C, T>();
}

class _PagingListViewState<C extends BasePaginatedCubit<T>, T>
    extends State<PagingListView<C, T>> {
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
    final cubit = widget.cubit ?? context.read<C>();
    if (cubit.state.items.isEmpty) {
      unawaited(cubit.loadMore());
    }
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadMore();
    }
  }

  /// Loads the next page, unless the last attempt failed: then the user
  /// decides through the retry button.
  void _loadMore() {
    final cubit = widget.cubit ?? context.read<C>();
    if (cubit.state.status.isFailure) return;
    unawaited(cubit.loadMore());
  }

  Widget _buildFooter(C cubit, BasePagingState<T> state) {
    if (state.status.isFailure) {
      return Center(
        child: TextButton.icon(
          onPressed: cubit.loadMore,
          icon: const Icon(Icons.refresh),
          label: Text(state.status.failureMessage ?? 'Retry'),
        ),
      );
    }
    // A page shorter than the viewport never scrolls, so reaching the footer
    // has to trigger the load as well.
    if (!state.status.isLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadMore();
      });
    }
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<C, BasePagingState<T>>(
      bloc: widget.cubit,
      builder: (context, state) {
        final cubit = widget.cubit ?? context.read<C>();

        if (state.items.isEmpty && state.status.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (state.items.isEmpty && state.status.isFailure) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(state.status.failureMessage ?? 'Error loading items'),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: cubit.refresh,
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        if (state.items.isEmpty) {
          return widget.emptyWidget ??
              const Center(child: Text('No items found'));
        }

        return RefreshIndicator(
          onRefresh: cubit.refresh,
          child: ListView.separated(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: widget.padding,
            itemCount: state.items.length + (state.isLastPage ? 0 : 1),
            separatorBuilder: (context, index) =>
                widget.separator ?? const SizedBox(height: 8),
            itemBuilder: (context, index) {
              if (index >= state.items.length) {
                return _buildFooter(cubit, state);
              }
              return widget.itemBuilder(context, state.items[index], index);
            },
          ),
        );
      },
    );
  }
}
