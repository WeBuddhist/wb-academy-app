import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'auth/sign_in_steps.dart';
import 'fake_accounts.dart';
import 'fake_lms.dart';
import 'open_app.dart';
import 'real_fonts.dart';

/// Letters stacked high and low, too many for a field on a phone.
const _long =
    'ཨོཾ་བསྒྲུབས་རྒྱུད་སྒྲུབ་བརྒྱུད་སྐྱབས་འགྲོ་སྒྲུབ་བརྒྱུད་བསྒྲུབས་རྒྱུད་སྒྲུབ་བརྒྱུད་'
    'སྐྱབས་འགྲོ་སྒྲུབ་བརྒྱུད་ཨོཾ་བསྒྲུབས་';

void main() {
  setUpAll(loadRealFonts);

  setUp(() async {
    useNewPhone();
    (await FakeLms.start()).answer = FakeAccounts().answer;
  });

  // Flutter cuts off what sticks out of a field, but only once the text is
  // longer than the field.
  for (final language in ['en', 'bo']) {
    testWidgets('a field shows stacked letters whole, in "$language"', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await openSignInScreen(tester, language: language);

      final field = find.byType(TextField).first;
      await tester.enterText(field, _long);
      // The cursor is as high as the field.
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();

      final (:top, :bottom) = await _inkAtTheEdges(
        tester,
        find.descendant(of: field, matching: find.byType(EditableText)),
      );
      expect(top, isFalse, reason: 'The vowels above are cut off');
      expect(bottom, isFalse, reason: 'The letters below are cut off');
    });
  }
}

/// Whether the letters in [field] reach the first and last row of its pixels.
/// Letters that are whole end before that.
Future<({bool top, bool bottom})> _inkAtTheEdges(
  WidgetTester tester,
  Finder field,
) async {
  final place = tester.getRect(field);
  final scale = tester.view.devicePixelRatio;
  final screen = tester.binding.renderViews.single.debugLayer! as OffsetLayer;
  final (pixels, width, height) = (await tester.runAsync(() async {
    final image = await screen.toImage(
      Rect.fromLTRB(
        (place.left * scale).ceilToDouble(),
        (place.top * scale).ceilToDouble(),
        (place.right * scale).floorToDouble(),
        (place.bottom * scale).floorToDouble(),
      ),
    );
    final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    return (bytes!, image.width, image.height);
  }))!;

  int brightness(int x, int y) {
    final at = (y * width + x) * 4;
    return pixels.getUint8(at) +
        pixels.getUint8(at + 1) +
        pixels.getUint8(at + 2);
  }

  bool isDark(int x, int y) => brightness(x, y) < 384;
  bool hasInk(int y) => Iterable<int>.generate(width).any((x) => isDark(x, y));
  // Otherwise there is nothing to see, and the test proves nothing.
  expect(Iterable<int>.generate(height).any(hasInk), isTrue);
  return (top: hasInk(0), bottom: hasInk(height - 1));
}
