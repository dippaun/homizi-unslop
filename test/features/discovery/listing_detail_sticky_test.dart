import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:homizi/features/discovery/listing_detail_screen.dart';

void main() {
  testWidgets('detail section headers pin below the glass title', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: ListingDetailScreen(listingId: 'lst_koramangala'),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('About this home'), findsOneWidget);
    final scrollable = find.byType(Scrollable).first;
    await tester.drag(scrollable, const Offset(0, -1500));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Whichever section is in view has its header pinned under the 52 px
    // glass title, not under the status bar.
    final headers = [
      for (final title in const [
        'About this home',
        'Location',
        'Host and trust',
        'Cost and details',
      ])
        if (find.text(title).evaluate().isNotEmpty) title,
    ];
    expect(headers, isNotEmpty);
    final tops = [for (final h in headers) tester.getTopLeft(find.text(h)).dy];
    // ignore: avoid_print
    print('headers $headers tops $tops');
    expect(
      tops.any((top) => top >= 52 && top < 120),
      isTrue,
      reason: 'a header is pinned just below the glass title',
    );
  });
}
