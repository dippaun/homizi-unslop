import 'package:flutter/material.dart';
import 'package:homizi/core/motion/homizi_motion.dart';
import 'package:homizi/ui/kit/mix/homizi_tokens.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// Skeleton loading for the real layout.
///
/// Wrap the screen's own widgets, built from placeholder data, and the
/// bones take each widget's real size. The shimmer is tinted from
/// [HomiziTokens.shimmerBase] and [HomiziTokens.shimmerHighlight], which
/// come from [HomiziColors], so no screen picks its own grey. With reduced
/// motion the bones sit still.
class HomiziSkeleton extends StatelessWidget {
  const HomiziSkeleton({required this.child, this.enabled = true, super.key});

  final Widget child;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (!enabled) {
      return child;
    }
    return HomiziMixScope.ensure(
      context,
      Builder(
        builder: (context) {
          final surface = HomiziTokens.surface.resolve(context);
          // Opaque colours: the bones are painted over real widgets.
          final base = Color.alphaBlend(
            HomiziTokens.shimmerBase.resolve(context),
            surface,
          );
          final highlight = Color.alphaBlend(
            HomiziTokens.shimmerHighlight.resolve(context),
            surface,
          );
          final PaintingEffect effect = homiziReduceMotion(context)
              ? SolidColorEffect(color: base)
              : ShimmerEffect(
                  baseColor: base,
                  highlightColor: highlight,
                  duration: const Duration(milliseconds: 1400),
                );
          // The placeholder text is never read out.
          return ExcludeSemantics(
            child: Skeletonizer(
              effect: effect,
              containersColor: base,
              child: child,
            ),
          );
        },
      ),
    );
  }
}
