import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:homizi/core/motion/flutter_test_env.dart';
import 'package:homizi/core/motion/homizi_motion.dart';

/// flutter_animate starts every [Animate] on a zero-length timer, which
/// `flutter test` reports as pending when a test ends on the frame that
/// mounted it. So under `flutter test` these widgets skip the animation and
/// show their end state, as `homiziPageSettle` does for paging.
bool get homiziAnimates => !homiziUnderFlutterTest;

/// Fade and small rise for something that arrives while the page is already
/// on screen, such as the next page of an infinite list. Uses the same
/// ease-out as the rest of HOMIZI's motion and does nothing under reduced
/// motion.
///
/// Pass the owner's [seen] set and an [id] so a card that scrolls away and
/// comes back does not play again.
class HomiziReveal extends StatefulWidget {
  const HomiziReveal({
    required this.child,
    this.enabled = true,
    this.seen,
    this.id,
    super.key,
  });

  final Widget child;
  final bool enabled;
  final Set<Object>? seen;
  final Object? id;

  @override
  State<HomiziReveal> createState() => _HomiziRevealState();
}

class _HomiziRevealState extends State<HomiziReveal> {
  late final bool _play =
      widget.enabled &&
      (widget.seen == null ||
          widget.id == null ||
          widget.seen!.add(widget.id!));

  @override
  Widget build(BuildContext context) {
    if (!homiziAnimates || homiziReduceMotion(context)) {
      return widget.child;
    }
    return Animate(
      autoPlay: _play,
      value: _play ? null : 1,
      effects: [
        FadeEffect(duration: 320.ms, curve: Curves.easeOutCubic),
        SlideEffect(
          begin: const Offset(0, 0.04),
          end: Offset.zero,
          duration: 320.ms,
          curve: Curves.easeOutCubic,
        ),
      ],
      child: widget.child,
    );
  }
}

/// Drives [builder] from a scroll position, 0 at [begin] pixels and 1 at
/// [end], with flutter_animate's scroll adapter. Reduced motion steps from 0
/// to 1 once [begin] is passed, so nothing eases.
class HomiziScrollLinked extends StatelessWidget {
  const HomiziScrollLinked({
    required this.controller,
    required this.builder,
    this.child,
    this.begin = 0,
    this.end = 80,
    super.key,
  });

  final ScrollController controller;
  final double begin;
  final double end;
  final Widget? child;
  final Widget Function(BuildContext context, double t, Widget? child) builder;

  @override
  Widget build(BuildContext context) {
    if (!homiziAnimates || homiziReduceMotion(context)) {
      return ListenableBuilder(
        listenable: controller,
        child: child,
        builder: (context, child) {
          final passed =
              controller.hasClients &&
              controller.positions.length == 1 &&
              controller.position.pixels > begin;
          return builder(context, passed ? 1 : 0, child);
        },
      );
    }
    return Animate(
      adapter: ScrollAdapter(controller, begin: begin, end: end),
      effects: [
        CustomEffect(
          builder: (context, value, child) => builder(context, value, child),
        ),
      ],
      child: child ?? const SizedBox.shrink(),
    );
  }
}
