import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'cut_off.dart';
import 'easy_to_tap.dart';
import 'real_fonts.dart';
import 'walk_every_screen.dart';

/// Tests that everything fits, shows in full and is large enough to tap on
/// [device].
///
/// Each device has a file of its own, because files run at the same time.
void testEverythingFits(
  String device,
  Size screen, {
  required double textScale,
}) {
  setUpAll(loadRealFonts);

  testEveryScreen(
    'everything fits on $device',
    screen: screen,
    textScale: textScale,
    check: (tester) async {
      expectNothingCutOff(tester);
      await expectEasyToTap(tester);
    },
  );
}
