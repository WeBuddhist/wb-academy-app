import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/texts.dart';
import 'look.dart';

/// Turns while the app is busy.
class Wait extends StatelessWidget {
  const Wait({super.key}) : size = 36, color = null, _line = 4;

  /// In a button, in place of its text or icon.
  const Wait.small({this.size = 20, this.color, super.key}) : _line = 2;

  final double size;

  /// The app's own, if none is given.
  final Color? color;

  /// How thick Android's circle is.
  final double _line;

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
              strokeWidth: _line,
              color: color,
              semanticsLabel: label,
            ),
    );
  }
}
