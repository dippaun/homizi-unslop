import 'dart:math' as math;

import 'package:custom_refresh_indicator/custom_refresh_indicator.dart';
import 'package:flutter/material.dart';
import 'package:homizi/core/motion/flutter_test_env.dart';
import 'package:homizi/core/motion/homizi_motion.dart';
import 'package:homizi/core/theme/homizi_colors.dart';

/// Branded pull-to-refresh: the list eases down and an orange Homizi badge
/// fills its ring as you pull, spins while loading and ticks when done.
///
/// Off under `flutter test`, so tests see the plain list.
class HomiziRefresh extends StatelessWidget {
  const HomiziRefresh({
    required this.onRefresh,
    required this.child,
    super.key,
  });

  final Future<void> Function() onRefresh;

  /// The page's scrollable. Its scroll notifications drive the indicator.
  final Widget child;

  static const _pull = 86.0;

  @override
  Widget build(BuildContext context) {
    if (homiziUnderFlutterTest) {
      return child;
    }
    final still = homiziReduceMotion(context);
    return CustomRefreshIndicator(
      key: const Key('homizi-refresh'),
      onRefresh: onRefresh,
      offsetToArmed: _pull,
      durations: const RefreshIndicatorDurations(
        completeDuration: Duration(milliseconds: 520),
      ),
      builder: (context, child, controller) => AnimatedBuilder(
        animation: controller,
        child: child,
        builder: (context, child) {
          final value = controller.value.clamp(0.0, 1.5);
          final shift = still ? 0.0 : _pull * 0.7 * value;
          return Stack(
            children: [
              Transform.translate(offset: Offset(0, shift), child: child),
              if (!controller.state.isIdle)
                Positioned(
                  top: MediaQuery.paddingOf(context).top + 8 + shift * 0.35,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Opacity(
                      opacity: value.clamp(0.0, 1.0),
                      child: _Badge(controller: controller, still: still),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
      child: child,
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.controller, required this.still});

  final IndicatorController controller;
  final bool still;

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    final done = state.isComplete || state.isFinalizing;
    final loading = state.isLoading || state.isSettling;
    final progress = controller.value.clamp(0.0, 1.0);
    final scale = done && !still ? 1.12 : 0.7 + 0.3 * progress;
    return Transform.scale(
      scale: scale,
      child: SizedBox.square(
        dimension: 48,
        child: Stack(
          alignment: Alignment.center,
          children: [
            DecoratedBox(
              decoration: const BoxDecoration(
                color: HomiziColors.logoOrange,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: HomiziColors.shadowStrong,
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: SizedBox.square(
                dimension: 48,
                child: Transform.rotate(
                  angle: still ? 0 : progress * math.pi,
                  child: Icon(
                    done ? Icons.check_rounded : Icons.home_rounded,
                    color: HomiziColors.white,
                    size: 24,
                  ),
                ),
              ),
            ),
            SizedBox.square(
              dimension: 56,
              child: CircularProgressIndicator(
                value: loading ? null : progress,
                strokeWidth: 3,
                color: HomiziColors.ink,
                backgroundColor: HomiziColors.clear,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
