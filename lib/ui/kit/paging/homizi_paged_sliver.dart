import 'package:flutter/material.dart';
import 'package:homizi/ui/kit/paging/homizi_state_card.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';

/// An infinite-scroll sliver with HOMIZI's four states already filled in:
/// first page ([skeleton]), next page ([skeleton] under the last card),
/// empty ([empty]) and error ([errorTitle], with a retry for both the first
/// and a later page).
///
/// Put it in a `CustomScrollView`. [state] comes from a `HomiziWindowPager`
/// or any `PagingController`.
class HomiziPagedSliver<T> extends StatelessWidget {
  const HomiziPagedSliver({
    required this.state,
    required this.fetchNextPage,
    required this.itemBuilder,
    required this.skeleton,
    required this.onRetry,
    this.empty,
    this.errorTitle = 'Could not load this list',
    this.errorMessage = 'Check your connection and try again.',
    this.threshold = 2,
    super.key,
  });

  final PagingState<int, T> state;
  final VoidCallback fetchNextPage;
  final ItemWidgetBuilder<T> itemBuilder;

  /// One placeholder row or card, built from the screen's real widget.
  final WidgetBuilder skeleton;
  final VoidCallback onRetry;
  final WidgetBuilder? empty;
  final String errorTitle;
  final String errorMessage;
  final int threshold;

  @override
  Widget build(BuildContext context) {
    return PagedSliverList<int, T>(
      state: state,
      fetchNextPage: fetchNextPage,
      builderDelegate: PagedChildBuilderDelegate<T>(
        itemBuilder: itemBuilder,
        invisibleItemsThreshold: threshold,
        firstPageProgressIndicatorBuilder: (context) => Column(
          key: const Key('paged-first-page-skeleton'),
          children: [skeleton(context), skeleton(context)],
        ),
        newPageProgressIndicatorBuilder: (context) => KeyedSubtree(
          key: const Key('paged-next-page-skeleton'),
          child: skeleton(context),
        ),
        noItemsFoundIndicatorBuilder:
            empty ??
            (context) => const HomiziStateCard(
              key: Key('paged-empty'),
              title: 'Nothing here yet',
              message: 'New items will show up here.',
            ),
        firstPageErrorIndicatorBuilder: (context, error) => HomiziStateCard(
          key: const Key('paged-first-page-error'),
          isError: true,
          icon: Icons.cloud_off_outlined,
          title: errorTitle,
          message: errorMessage,
          actionLabel: 'Try again',
          onAction: onRetry,
        ),
        newPageErrorIndicatorBuilder: (context, error) => HomiziStateCard(
          key: const Key('paged-next-page-error'),
          isError: true,
          icon: Icons.cloud_off_outlined,
          title: 'Could not load more',
          message: 'The rest of the list did not load.',
          actionLabel: 'Try again',
          onAction: onRetry,
        ),
      ),
    );
  }
}
