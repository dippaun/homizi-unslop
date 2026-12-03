import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:homizi/core/motion/flutter_test_env.dart';
import 'package:homizi/core/motion/homizi_motion.dart';
import 'package:homizi/core/theme/homizi_colors.dart';

/// Indexed shell for the main tabs. The bottom bar lives in the app chrome
/// so the same bar sits on Home and on routes outside this shell.
///
/// Switching tabs plays Material fade-through on the arriving tab. The
/// branches stay in their indexed stack, so each tab keeps its scroll.
class HomeShell extends StatefulWidget {
  const HomeShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
    value: 1,
  );

  @override
  void didUpdateWidget(HomeShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    final moved =
        oldWidget.navigationShell.currentIndex !=
        widget.navigationShell.currentIndex;
    if (moved && !homiziUnderFlutterTest && !homiziReduceMotion(context)) {
      _fade.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeThroughTransition(
      animation: _fade,
      secondaryAnimation: kAlwaysDismissedAnimation,
      fillColor: HomiziColors.clear,
      child: widget.navigationShell,
    );
  }
}
