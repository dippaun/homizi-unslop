import 'package:flutter/material.dart';
import 'package:homizi/core/theme/homizi_colors.dart';
import 'package:mix/mix.dart';

/// HOMIZI design tokens for Mix.
///
/// Every value is read from [HomiziColors] and [HomiziSpace], so a hex still
/// lives only in `homizi_colors.dart`. Kit widgets name a token instead of a
/// colour, and a variant can swap one token for another (the Post Property
/// purple, for instance) without touching the widget.
abstract final class HomiziTokens {
  // Colours.
  static const accent = ColorToken('homizi.accent');
  static const accentTint = ColorToken('homizi.accentTint');
  static const ink = ColorToken('homizi.ink');
  static const inkSoft = ColorToken('homizi.inkSoft');
  static const muted = ColorToken('homizi.muted');
  static const soft = ColorToken('homizi.soft');
  static const surface = ColorToken('homizi.surface');
  static const line = ColorToken('homizi.line');
  static const clear = ColorToken('homizi.clear');
  static const error = ColorToken('homizi.error');
  static const errorWash = ColorToken('homizi.errorWash');
  static const flowAccent = ColorToken('homizi.flowAccent');
  static const flowWash = ColorToken('homizi.flowWash');
  static const shadowSoft = ColorToken('homizi.shadowSoft');
  static const shimmerBase = ColorToken('homizi.shimmerBase');
  static const shimmerHighlight = ColorToken('homizi.shimmerHighlight');

  // Spacing.
  static const spaceXxs = SpaceToken('homizi.space.xxs');
  static const spaceXs = SpaceToken('homizi.space.xs');
  static const spaceSm = SpaceToken('homizi.space.sm');
  static const spaceMd = SpaceToken('homizi.space.md');
  static const spaceLg = SpaceToken('homizi.space.lg');
  static const spaceXl = SpaceToken('homizi.space.xl');

  // Radii.
  static const radius = RadiusToken('homizi.radius');
  static const radiusTile = RadiusToken('homizi.radius.tile');
  static const radiusCard = RadiusToken('homizi.radius.card');

  /// The token values, all derived from [HomiziColors] and [HomiziSpace].
  static final Map<MixToken<Object>, Object> values = {
    accent: HomiziColors.logoOrange,
    accentTint: HomiziColors.logoOrange.withValues(alpha: 0.10),
    ink: HomiziColors.ink,
    inkSoft: HomiziColors.inkSoft,
    muted: HomiziColors.muted,
    soft: HomiziColors.soft,
    surface: HomiziColors.white,
    line: HomiziColors.line,
    clear: HomiziColors.clear,
    error: HomiziColors.error,
    errorWash: HomiziColors.errorWash,
    flowAccent: HomiziColors.homiziPurple,
    flowWash: HomiziColors.homiziLavender,
    // Skeleton shimmer: ink at low alpha over the soft surface.
    shadowSoft: HomiziColors.shadowSoft,
    shimmerBase: HomiziColors.inkSoft.withValues(alpha: 0.10),
    shimmerHighlight: HomiziColors.inkSoft.withValues(alpha: 0.04),
    spaceXxs: HomiziSpace.xxs,
    spaceXs: HomiziSpace.xs,
    spaceSm: HomiziSpace.sm,
    spaceMd: HomiziSpace.md,
    spaceLg: HomiziSpace.lg,
    spaceXl: HomiziSpace.xl,
    radius: const Radius.circular(HomiziSpace.radius),
    radiusTile: const Radius.circular(16),
    radiusCard: const Radius.circular(HomiziSpace.cardRadius),
  };
}

/// Installs [HomiziTokens] for everything below it.
///
/// The app wraps itself once. Kit widgets also call [HomiziMixScope.ensure],
/// so they still resolve their tokens when a test or a preview pumps one on
/// its own.
class HomiziMixScope extends StatelessWidget {
  const HomiziMixScope({required this.child, super.key});

  final Widget child;

  /// Wraps [child] only when no scope with HOMIZI tokens is above it.
  static Widget ensure(BuildContext context, Widget child) {
    final existing = MixScope.maybeOf(context, 'tokens');
    if (existing != null &&
        existing.tokens?.containsKey(HomiziTokens.accent) == true) {
      return child;
    }
    return HomiziMixScope(child: child);
  }

  @override
  Widget build(BuildContext context) {
    return MixScope(tokens: HomiziTokens.values, child: child);
  }
}
