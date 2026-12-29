import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'cut_off.dart';
import 'easy_to_tap.dart';
import 'real_fonts.dart';
import 'walk_every_screen.dart';

/// Everything fits, shows in full and is large enough to tap.
void main() {
  setUpAll(loadRealFonts);

  const screens = {
    'a small phone with large text': (Size(320, 568), 2.0),
    'a small phone held sideways': (Size(568, 320), 1.0),
    'a tablet': (Size(1024, 768), 1.0),
    'a tablet with large text': (Size(1024, 768), 2.0),
  };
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
