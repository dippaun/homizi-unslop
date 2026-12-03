import 'package:flutter/widgets.dart';
import 'package:mix/mix.dart';

import 'homizi_tokens.dart';

/// Named variants shared by the kit. A widget turns a variant on with
/// `style.applyVariants([...])`, so state never needs an `if` around a colour.
abstract final class HomiziVariants {
  static const selected = NamedVariant('selected');
  static const dense = NamedVariant('dense');
  static const flow = NamedVariant('flow');
  static const error = NamedVariant('error');
}

/// Reusable Mix styles for the kit. Colours, spacing and radii are tokens.
abstract final class HomiziStyles {
  /// One tappable choice: grey tile, orange border and tint when selected.
  static BoxStyler optionTile() {
    return BoxStyler()
        .color(HomiziTokens.soft())
        .borderRadius(.all(HomiziTokens.radiusTile()))
        .border(.color(HomiziTokens.clear()).width(2))
        .animate(
          AnimationConfig.easeOutCubic(const Duration(milliseconds: 180)),
        )
        .variant(
          HomiziVariants.selected,
          BoxStyler()
              .color(HomiziTokens.accentTint())
              .border(.color(HomiziTokens.accent()).width(2)),
        );
  }

  /// Tile label. Always ink, never a light colour.
  static TextStyler optionLabel() {
    return TextStyler()
        .fontFamily('PlusJakartaSans')
        .fontWeight(.w700)
        .fontSize(13)
        .height(1.25)
        .color(HomiziTokens.ink())
        .textAlign(.center)
        .maxLines(3)
        .overflow(.ellipsis);
  }

  /// Tile caption under the label.
  static TextStyler optionSubtitle() {
    return TextStyler()
        .fontSize(11)
        .color(HomiziTokens.muted())
        .textAlign(.center)
        .overflow(.ellipsis);
  }

  /// Bar that holds a sticky call to action.
  static BoxStyler stickyCta() {
    return BoxStyler().color(HomiziTokens.surface()).shadows([
      BoxShadowMix(
        color: HomiziTokens.shadowSoft(),
        blurRadius: 16,
        offset: const Offset(0, -2),
      ),
    ]);
  }

  /// White card with a hairline: the base for state cards and list cards.
  static BoxStyler card() {
    return BoxStyler()
        .color(HomiziTokens.surface())
        .borderRadius(.all(HomiziTokens.radiusCard()))
        .border(.color(HomiziTokens.line()).width(1))
        .padding(.all(HomiziTokens.spaceMd()))
        .variant(
          HomiziVariants.error,
          BoxStyler()
              .color(HomiziTokens.errorWash())
              .border(.color(HomiziTokens.error()).width(1)),
        );
  }
}
