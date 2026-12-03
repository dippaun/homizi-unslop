import 'package:flutter/material.dart';
import 'package:homizi/core/motion/flutter_test_env.dart';
import 'package:homizi/core/motion/homizi_motion.dart';
import 'package:homizi/core/theme/homizi_colors.dart';
import 'package:smooth_sheets/smooth_sheets.dart';

/// True when sheets should use smooth_sheets snapping. Under `flutter test`
/// and reduced motion the plain Material bottom sheet is used instead.
bool homiziSnapSheetsOn(BuildContext context) =>
    !homiziUnderFlutterTest && !homiziReduceMotion(context);

/// A bottom sheet that rests at [snaps] (fractions of its full height) and
/// springs between them. Drag the grabber or the scrolled content to move it;
/// drag below the lowest snap to dismiss.
///
/// The [builder] should return a scrollable (a [ListView] or
/// [SingleChildScrollView]) so long content scrolls once the sheet is open.
Future<T?> showHomiziSnapSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  List<double> snaps = const [0.55, 1],
  double initial = 0.55,
  double heightFactor = 0.88,
  bool useRootNavigator = true,
}) {
  if (!homiziSnapSheetsOn(context)) {
    return showModalBottomSheet<T>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useRootNavigator: useRootNavigator,
      builder: (context) => SafeArea(child: builder(context)),
    );
  }
  final route = ModalSheetRoute<T>(
    swipeDismissible: true,
    barrierColor: HomiziColors.shadowStrong,
    transitionDuration: const Duration(milliseconds: 380),
    builder: (context) {
      final height = MediaQuery.sizeOf(context).height * heightFactor;
      return Sheet(
        initialOffset: SheetOffset(initial),
        snapGrid: SheetSnapGrid(
          snaps: [for (final snap in snaps) SheetOffset(snap)],
        ),
        scrollConfiguration: const SheetScrollConfiguration(),
        decoration: const MaterialSheetDecoration(
          size: SheetSize.fit,
          color: HomiziColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          clipBehavior: Clip.antiAlias,
        ),
        child: SizedBox(
          height: height,
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                const _Grabber(),
                Expanded(child: builder(context)),
              ],
            ),
          ),
        ),
      );
    },
  );
  return Navigator.of(context, rootNavigator: useRootNavigator).push(route);
}

class _Grabber extends StatelessWidget {
  const _Grabber();

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const Key('homizi-snap-sheet-grabber'),
      padding: const EdgeInsets.only(top: 10, bottom: 8),
      child: Container(
        width: 40,
        height: 5,
        decoration: BoxDecoration(
          color: HomiziColors.line,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
    );
  }
}
