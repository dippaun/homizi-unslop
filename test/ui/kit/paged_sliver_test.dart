import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:homizi/ui/kit/kit.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';

Widget _host(PagingState<int, int> state, {VoidCallback? onRetry}) {
  return MaterialApp(
    home: Scaffold(
      body: CustomScrollView(
        slivers: [
          HomiziPagedSliver<int>(
            state: state,
            fetchNextPage: () {},
            onRetry: onRetry ?? () {},
            skeleton: (context) => const SizedBox(height: 40, child: Text('s')),
            itemBuilder: (context, item, index) =>
                SizedBox(height: 40, child: Text('item $item')),
          ),
        ],
      ),
    ),
  );
}

void main() {
  testWidgets('first page shows skeletons', (tester) async {
    await tester.pumpWidget(_host(PagingState<int, int>(isLoading: true)));
    expect(find.byKey(const Key('paged-first-page-skeleton')), findsOneWidget);
  });

  testWidgets('empty list shows the empty card', (tester) async {
    await tester.pumpWidget(
      _host(
        PagingState<int, int>(
          pages: const [<int>[]],
          keys: const [1],
          hasNextPage: false,
        ),
      ),
    );
    expect(find.byKey(const Key('paged-empty')), findsOneWidget);
  });

  testWidgets('first page error offers a retry', (tester) async {
    var retries = 0;
    await tester.pumpWidget(
      _host(PagingState<int, int>(error: 'boom'), onRetry: () => retries++),
    );
    expect(find.byKey(const Key('paged-first-page-error')), findsOneWidget);
    await tester.tap(find.text('Try again'));
    expect(retries, 1);
  });

  testWidgets('next page loading and error sit under the items', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        PagingState<int, int>(
          pages: const [
            [1, 2],
          ],
          keys: const [1],
          isLoading: true,
        ),
      ),
    );
    expect(find.text('item 2'), findsOneWidget);
    expect(find.byKey(const Key('paged-next-page-skeleton')), findsOneWidget);

    await tester.pumpWidget(
      _host(
        PagingState<int, int>(
          pages: const [
            [1, 2],
          ],
          keys: const [1],
          error: 'boom',
        ),
      ),
    );
    expect(find.byKey(const Key('paged-next-page-error')), findsOneWidget);
  });

  test('window pager reveals one page at a time and resets on a new key', () {
    final pager = HomiziWindowPager<int>(pageSize: 3, settle: Duration.zero);
    final items = List.generate(8, (i) => i);
    var state = pager.stateFor(items, resetKey: 'a');
    expect(pager.loaded, 3);
    expect(state.hasNextPage, isTrue);
    pager.fetchNext(() {});
    state = pager.stateFor(items, resetKey: 'a');
    expect(pager.loaded, 6);
    pager.fetchNext(() {});
    state = pager.stateFor(items, resetKey: 'a');
    expect(pager.loaded, 8);
    expect(state.hasNextPage, isFalse);
    pager.stateFor(items, resetKey: 'b');
    expect(pager.loaded, 3);
  });
}
