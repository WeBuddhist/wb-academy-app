import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'walk_every_screen.dart';

/// Text stands out enough from what is behind it.
///
/// This doesn't load the real fonts. Flutter then draws letters as solid blocks,
/// whose colour it can measure. Thin letters blend with what is behind them and
/// measure paler than they are.
void main() {
  testEveryScreen(
    'text is easy to read',
    // Large enough that nothing scrolls: text that is half scrolled away can't
    // be measured.
    screen: const Size(1024, 4000),
    // Chinese letters are hollow blocks here. In the smallest text, their lines
    // would be too thin to show their colour. The limits stay those for text of
    // the ordinary size.
    textScale: 1.3,
    check: (tester) =>
        expectLater(tester, meetsGuideline(textContrastGuideline)),
  );
}
