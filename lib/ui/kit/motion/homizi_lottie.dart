import 'package:flutter/material.dart';
import 'package:homizi/core/motion/flutter_test_env.dart';
import 'package:homizi/core/motion/homizi_motion.dart';
import 'package:lottie/lottie.dart';

/// Bundled LottieFiles animations, recoloured to HomiziColors.
/// Sources and licenses: docs/LOTTIE_SOURCES.md.
abstract final class HomiziLottieAsset {
  static const success = 'assets/lottie/homizi_success.json';
  static const kycDone = 'assets/lottie/homizi_kyc_done.json';
  static const empty = 'assets/lottie/homizi_empty.json';
}

/// Plays a bundled Lottie. Under flutter test, with reduced motion, or if
/// the file fails to load, the [fallback] (the old static icon) is shown.
class HomiziLottie extends StatelessWidget {
  const HomiziLottie({
    required this.asset,
    required this.size,
    required this.fallback,
    super.key,
    this.repeat = false,
  });

  final String asset;
  final double size;
  final Widget fallback;
  final bool repeat;

  @override
  Widget build(BuildContext context) {
    if (homiziUnderFlutterTest || homiziReduceMotion(context)) {
      return fallback;
    }
    return Semantics(
      excludeSemantics: true,
      child: Lottie.asset(
        asset,
        width: size,
        height: size,
        repeat: repeat,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stack) => fallback,
      ),
    );
  }
}
