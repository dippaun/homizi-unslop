import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:homizi/core/motion/flutter_test_env.dart';
import 'package:homizi/core/motion/homizi_motion.dart';
import 'package:homizi/core/theme/homizi_colors.dart';

/// Material container transform: a card grows into its detail page and
/// shrinks back on Back.
///
/// Under reduced motion or `flutter test` the card keeps its plain tap
/// ([fallbackOpen]), so routes and URLs behave exactly as before.
class HomiziContainerTransform extends StatelessWidget {
  const HomiziContainerTransform({
    required this.closedBuilder,
    required this.openBuilder,
    required this.fallbackOpen,
    super.key,
    this.radius = 24,
  });

  /// Builds the card. Call the given callback to open.
  final Widget Function(BuildContext context, VoidCallback open) closedBuilder;

  /// Builds the detail page shown at the end of the transform.
  final WidgetBuilder openBuilder;

  /// Plain navigation used when the transform is off.
  final VoidCallback fallbackOpen;
  final double radius;

  static const duration = Duration(milliseconds: 460);

  @override
  Widget build(BuildContext context) {
    if (homiziUnderFlutterTest || homiziReduceMotion(context)) {
      return closedBuilder(context, fallbackOpen);
    }
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
    );
    // The card's own shadow is clipped by the container, so draw it outside.
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: const [
          BoxShadow(
            color: HomiziColors.shadow,
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: OpenContainer<void>(
        useRootNavigator: true,
        tappable: false,
        transitionType: ContainerTransitionType.fadeThrough,
        transitionDuration: duration,
        closedShape: shape,
        middleColor: HomiziColors.surface,
        closedBuilder: closedBuilder,
        openBuilder: (context, _) => openBuilder(context),
      ),
    );
  }
}
