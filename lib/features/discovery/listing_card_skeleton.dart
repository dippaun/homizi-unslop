import 'package:flutter/material.dart';
import 'package:homizi/features/discovery/data/demo_catalog.dart';
import 'package:homizi/features/discovery/listing_card.dart';
import 'package:homizi/ui/kit/kit.dart';

/// The real [ListingCard] on placeholder data, drawn as a skeleton. It takes
/// the card's exact size, so the list does not jump when homes arrive.
class ListingCardSkeleton extends StatelessWidget {
  const ListingCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: HomiziSkeleton(
        child: ListingCard(listing: DemoCatalog.listings.first),
      ),
    );
  }
}
