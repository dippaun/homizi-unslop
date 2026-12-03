import 'package:animated_toggle_switch/animated_toggle_switch.dart';
import 'package:flutter/material.dart';
import 'package:homizi/core/l10n/translate.dart';
import 'package:homizi/core/motion/flutter_test_env.dart';
import 'package:homizi/core/motion/homizi_motion.dart';
import 'package:homizi/core/theme/homizi_colors.dart';

/// animated_toggle_switch is used outside tests and reduced motion; the
/// original chips and switches stay as the fallback.
bool homiziTogglesOn(BuildContext context) =>
    !homiziUnderFlutterTest && !homiziReduceMotion(context);

/// One choice of a [HomiziChoiceToggle].
class HomiziChoice<T> {
  const HomiziChoice(this.value, this.label, {this.icon, this.key});

  final T value;
  final String label;
  final IconData? icon;

  /// Kept on the label so finders that used the old chip key still work.
  final Key? key;
}

/// A 2–4 way selector: an orange pill slides to the picked choice.
/// [current] may be null (nothing picked yet).
class HomiziChoiceToggle<T> extends StatelessWidget {
  const HomiziChoiceToggle({
    required this.choices,
    required this.current,
    required this.onChanged,
    required this.fallback,
    super.key,
    this.height = 46,
  }) : assert(choices.length >= 2 && choices.length <= 4);

  final List<HomiziChoice<T>> choices;
  final T? current;
  final ValueChanged<T> onChanged;

  /// The widget used before (chips or segments) for tests and reduced motion.
  final Widget fallback;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (!homiziTogglesOn(context)) {
      return fallback;
    }
    final values = [for (final choice in choices) choice.value];
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 120.0 * choices.length;
        final slot = (width - 8) / choices.length;
        return AnimatedToggleSwitch<T?>.size(
          current: current,
          values: values,
          allowUnlistedValues: true,
          height: height,
          indicatorSize: Size.fromWidth(slot),
          borderWidth: 3,
          animationCurve: Curves.easeOutBack,
          animationDuration: const Duration(milliseconds: 380),
          iconOpacity: 1,
          selectedIconScale: 1,
          style: ToggleStyle(
            backgroundColor: HomiziColors.soft,
            borderColor: HomiziColors.line,
            indicatorColor: HomiziColors.logoOrange,
            borderRadius: BorderRadius.circular(height / 2),
            indicatorBorderRadius: BorderRadius.circular(height / 2),
          ),
          onChanged: (value) {
            if (value != null) {
              onChanged(value);
            }
          },
          customIconBuilder: (context, local, global) {
            final choice = choices[values.indexOf(local.value as T)];
            final selected = local.value == current;
            final color = Color.lerp(
              HomiziColors.ink,
              HomiziColors.white,
              selected ? local.animationValue : 0,
            )!;
            return Row(
              key: choice.key,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (choice.icon != null) ...[
                  Icon(choice.icon, size: 18, color: color),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    homiziText(context, choice.label),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

/// A [SwitchListTile] whose switch is an animated_toggle_switch dual toggle
/// with a rolling knob.
class HomiziSwitchTile extends StatelessWidget {
  const HomiziSwitchTile({
    required this.title,
    required this.value,
    required this.onChanged,
    super.key,
    this.subtitle,
    this.contentPadding,
  });

  final Widget title;
  final Widget? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final EdgeInsetsGeometry? contentPadding;

  @override
  Widget build(BuildContext context) {
    if (!homiziTogglesOn(context)) {
      return SwitchListTile(
        title: title,
        subtitle: subtitle,
        value: value,
        onChanged: onChanged,
        contentPadding: contentPadding,
      );
    }
    final change = onChanged;
    return ListTile(
      title: title,
      subtitle: subtitle,
      contentPadding: contentPadding,
      onTap: change == null ? null : () => change(!value),
      trailing: AnimatedToggleSwitch<bool>.dual(
        current: value,
        first: false,
        second: true,
        height: 32,
        spacing: 10,
        indicatorSize: const Size.square(26),
        animationCurve: Curves.easeOutBack,
        animationDuration: const Duration(milliseconds: 320),
        active: change != null,
        style: const ToggleStyle(
          borderColor: HomiziColors.clear,
          indicatorColor: HomiziColors.white,
          boxShadow: [
            BoxShadow(
              color: HomiziColors.shadow,
              blurRadius: 4,
              offset: Offset(0, 1),
            ),
          ],
        ),
        styleBuilder: (on) => ToggleStyle(
          backgroundColor: on ? HomiziColors.logoOrange : HomiziColors.line,
        ),
        iconBuilder: (on) => Icon(
          on ? Icons.check_rounded : Icons.close_rounded,
          size: 16,
          color: on ? HomiziColors.logoOrange : HomiziColors.muted,
        ),
        onChanged: change,
      ),
    );
  }
}
