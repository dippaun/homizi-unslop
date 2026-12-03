import 'package:flutter/material.dart';
import 'package:homizi/ui/kit/mix/homizi_styles.dart';
import 'package:homizi/ui/kit/mix/homizi_tokens.dart';
import 'package:mix/mix.dart';

/// Sits in [Scaffold.bottomNavigationBar], above the shell nav and clear of
/// the scrolling content. Surface, shadow and spacing come from Mix tokens.
class StickyCta extends StatelessWidget {
  const StickyCta({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return HomiziMixScope.ensure(
      context,
      Box(
        style: HomiziStyles.stickyCta(),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: child,
          ),
        ),
      ),
    );
  }
}
