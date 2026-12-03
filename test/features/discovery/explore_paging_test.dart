import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:homizi/app.dart';
import 'package:homizi/core/routing/route_paths.dart';
import 'package:homizi/features/discovery/listing_card.dart';
import 'package:homizi/features/session/session_controller.dart';
import 'package:homizi/features/session/session_state.dart';

class _Ready extends SessionController {
  @override
  SessionState build() => const SessionState(
    phase: SessionPhase.ready,
    contact: 'ananya@example.test',
    role: AccountRole.tenant,
    policyVersion: '2026-10-11-draft',
  );
}

Future<void> _openExplore(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [sessionProvider.overrideWith(_Ready.new)],
      child: const HomiziApp(),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  GoRouter.of(
    tester.element(find.byKey(const Key('home-screen'))),
  ).go(RoutePaths.explore);
  await tester.pump();
  // The AI hold is 1.2 s; skeletons show until then.
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  testWidgets('explore loads more homes as it scrolls', (tester) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _openExplore(tester);
    await tester.pump(const Duration(seconds: 2));
    expect(find.byKey(const Key('explore-skeleton')), findsNothing);
    expect(find.byType(ListingCard), findsWidgets);
    final scrollable = find.byType(Scrollable).first;
    double extent() =>
        tester.state<ScrollableState>(scrollable).position.maxScrollExtent;
    final start = extent();
    for (var i = 0; i < 4; i++) {
      await tester.drag(scrollable, const Offset(0, -3000));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
    }
    // Each page that lands makes the list longer: it is endless, not a
    // single batch.
    expect(extent(), greaterThan(start));
    // Let the arriving cards finish their fade.
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('explore filter and sort bar stays pinned while scrolling', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _openExplore(tester);
    await tester.pump(const Duration(seconds: 2));

    final bar = find.byKey(const Key('explore-sticky-filter-bar'));
    expect(bar, findsOneWidget);
    final before = tester.getTopLeft(bar).dy;
    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, -900),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(bar, findsOneWidget);
    final after = tester.getTopLeft(bar).dy;
    expect(after, lessThanOrEqualTo(before));
    expect(after, greaterThanOrEqualTo(0));
    expect(find.byKey(const Key('explore-sort-chip')), findsOneWidget);
  });
}
