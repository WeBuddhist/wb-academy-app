import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'cut_off.dart';
import 'easy_to_tap.dart';
import 'real_fonts.dart';
import 'walk_every_screen.dart';

/// Tests that everything fits, shows in full and is large enough to tap, on
/// each of [screens].
///
/// Phones and tablets have a file each, so that they run at the same time.
void testEverythingFits(Map<String, (Size, double textScale)> screens) {
  setUpAll(loadRealFonts);

  for (final MapEntry(key: name, value: (screen, textScale))
      in screens.entries) {
    group(name, () {
      testEveryScreen(
        'everything fits',
        screen: screen,
        textScale: textScale,
        check: (tester) async {
          expectNothingCutOff(tester);
          await expectEasyToTap(tester);
        },
      );
    });
  }
}
