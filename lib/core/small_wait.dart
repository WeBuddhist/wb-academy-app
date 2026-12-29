import 'package:material_ui/material_ui.dart';

import '../l10n/texts.dart';

/// Turns in place of a button's text while the app does what it says.
class SmallWait extends StatelessWidget {
  const SmallWait({super.key});

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 20,
    child: CircularProgressIndicator(
      strokeWidth: 2,
      semanticsLabel: Texts.of(context).coreAccessibilityPleaseWait,
    ),
  );
}
