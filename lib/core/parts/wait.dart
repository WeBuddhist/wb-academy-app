import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/texts.dart';
import '../motion.dart';
import 'look.dart';

/// What will be there, in [child], while the app waits for it.
class Outline extends StatelessWidget {
  const Outline({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    label: Texts.of(context).coreAccessibilityPleaseWait,
    child: Breathing(child: child),
  );
}

/// A line of text or a box in an [Outline].
class OutlineBlock extends StatelessWidget {
  const OutlineBlock({
    required this.width,
    required this.height,
    this.corners = const BorderRadius.all(Radius.circular(6)),
    super.key,
  });

  /// How much of the width there is, up to 1.
  final double width;
  final double height;
  final BorderRadius corners;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    heightFactor: 1,
    child: FractionallySizedBox(
      widthFactor: width,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceDim,
          borderRadius: corners,
        ),
      ),
    ),
  );
}

/// Turns while the app is busy: in a button, in place of its text or icon, or
/// where a video will be.
class Wait extends StatelessWidget {
  const Wait({this.size = 20, this.color, super.key});

  final double size;

  /// The app's own, if none is given.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final label = Texts.of(context).coreAccessibilityPleaseWait;
    return SizedBox.square(
      dimension: size,
      child: usesCupertino(context)
          ? Semantics(
              label: label,
              child: CupertinoActivityIndicator(
                radius: size / 2,
                color: color ?? Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            )
          : CircularProgressIndicator(
              strokeWidth: 2,
              color: color,
              semanticsLabel: label,
            ),
    );
  }
}
