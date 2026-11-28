import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:homizi/core/theme/homizi_colors.dart';

/// Surface behind an app bar. Solid at rest. Once the page body scrolls it
/// turns translucent, blurs what passes under it (sigma up to 12) and gains
/// a hairline. It listens to the enclosing Scaffold's scroll notifications,
/// so no controller has to be passed in.
class HomiziBarGlass extends StatefulWidget {
  const HomiziBarGlass({this.color = HomiziColors.white, super.key});

  final Color color;

  @override
  State<HomiziBarGlass> createState() => _HomiziBarGlassState();
}

class _HomiziBarGlassState extends State<HomiziBarGlass> {
  final _t = ValueNotifier<double>(0);
  ScrollNotificationObserverState? _observer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _observer?.removeListener(_onScroll);
    _observer = ScrollNotificationObserver.maybeOf(context)
      ?..addListener(_onScroll);
  }

  void _onScroll(ScrollNotification notification) {
    if (notification.depth != 0 ||
        notification.metrics.axis != Axis.vertical ||
        notification is ScrollMetricsNotification) {
      return;
    }
    _t.value = (notification.metrics.pixels / 32).clamp(0.0, 1.0);
  }

  @override
  void dispose() {
    _observer?.removeListener(_onScroll);
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: _t,
      builder: (context, t, _) {
        final surface = DecoratedBox(
          decoration: BoxDecoration(
            color: widget.color.withValues(alpha: 1 - 0.28 * t),
            border: Border(
              bottom: BorderSide(color: HomiziColors.line.withValues(alpha: t)),
            ),
          ),
          child: const SizedBox.expand(),
        );
        if (t == 0) {
          return surface;
        }
        return ClipRect(
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 12 * t, sigmaY: 12 * t),
            child: surface,
          ),
        );
      },
    );
  }
}

/// [AppBar] with a [HomiziBarGlass] surface. Takes the same arguments the
/// app already uses, so swapping it in changes nothing at rest.
class HomiziAppBar extends StatelessWidget implements PreferredSizeWidget {
  const HomiziAppBar({
    this.leading,
    this.automaticallyImplyLeading = true,
    this.title,
    this.actions,
    this.bottom,
    this.elevation,
    this.scrolledUnderElevation,
    this.backgroundColor,
    this.foregroundColor,
    this.surfaceTintColor,
    this.centerTitle,
    this.toolbarHeight,
    this.leadingWidth,
    super.key,
  });

  final Widget? leading;
  final bool automaticallyImplyLeading;
  final Widget? title;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;
  final double? elevation;
  final double? scrolledUnderElevation;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final Color? surfaceTintColor;
  final bool? centerTitle;
  final double? toolbarHeight;
  final double? leadingWidth;

  @override
  Size get preferredSize => Size.fromHeight(
    (toolbarHeight ?? 64) + (bottom?.preferredSize.height ?? 0),
  );

  @override
  Widget build(BuildContext context) {
    final theme = AppBarTheme.of(context);
    final base = backgroundColor ?? theme.backgroundColor ?? HomiziColors.white;
    // A see-through caller colour has nothing to frost.
    final glass = base.a >= 1;
    return AppBar(
      leading: leading,
      automaticallyImplyLeading: automaticallyImplyLeading,
      title: title,
      actions: actions,
      bottom: bottom,
      elevation: elevation,
      scrolledUnderElevation: glass ? 0 : scrolledUnderElevation,
      backgroundColor: glass ? HomiziColors.clear : base,
      foregroundColor: foregroundColor,
      surfaceTintColor: glass ? HomiziColors.clear : surfaceTintColor,
      centerTitle: centerTitle,
      toolbarHeight: toolbarHeight,
      leadingWidth: leadingWidth,
      flexibleSpace: glass ? HomiziBarGlass(color: base) : null,
    );
  }
}
