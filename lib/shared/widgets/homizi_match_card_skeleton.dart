import 'package:flutter/material.dart';
import 'package:homizi/shared/widgets/homizi_match_card.dart';
import 'package:homizi/ui/kit/kit.dart';

/// A roommate or match card on placeholder data, drawn as a skeleton so it
/// takes the real card's size.
class HomiziMatchCardSkeleton extends StatelessWidget {
  const HomiziMatchCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: HomiziSkeleton(
        child: IgnorePointer(
          child: HomiziMatchCard(
            title: 'Placeholder name',
            price: '₹10,000 – 15,000',
            locality: 'Placeholder area',
            person: true,
            photoSeed: 'skeleton',
            chips: const [
              HomiziCardChip('26 · Designer'),
              HomiziCardChip('Moves in soon'),
            ],
            footer: FilledButton(
              onPressed: () {},
              child: const Text('Connect'),
            ),
          ),
        ),
      ),
    );
  }
}
