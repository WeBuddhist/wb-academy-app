import 'dart:math';
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoTextField;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wb_academy/core/parts/boxes.dart';
import 'package:wb_academy/core/parts/buttons.dart';
import 'package:wb_academy/core/parts/next_page.dart';

import 'auth/sign_in_steps.dart';
import 'both_phones.dart';
import 'fake_accounts.dart';
import 'fake_courses.dart';
import 'fake_lms.dart';
import 'open_app.dart';
import 'real_fonts.dart';
import 'wait_for.dart';

/// Letters stacked high and low, too many for a field on a phone.
const _long =
    'ཨོཾ་བསྒྲུབས་རྒྱུད་སྒྲུབ་བརྒྱུད་སྐྱབས་འགྲོ་སྒྲུབ་བརྒྱུད་བསྒྲུབས་རྒྱུད་སྒྲུབ་བརྒྱུད་'
    'སྐྱབས་འགྲོ་སྒྲུབ་བརྒྱུད་ཨོཾ་བསྒྲུབས་';

void main() {
  late FakeAccounts accounts;

  setUpAll(loadRealFonts);

  setUp(() async {
    useNewPhone();
    accounts = FakeAccounts();
    (await FakeLms.start()).answer = accounts.answer;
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

      final field = find
          .byWidgetPredicate(
            (it) => it is TextField || it is CupertinoTextField,
          )
          .first;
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
    }, variant: bothPhones);

    testWidgets('lines of a course name do not touch, in "$language"', (
      tester,
    ) async {
      final FakeCourses(:current, :others) = accounts.courses;
      (current!['course']! as Map)['name'] = _long;
      (others.first['course']! as Map)['name'] = _long;
      useTallScreen(tester);
      await openSignInScreen(tester, language: language);
      await tester.enterText(find.byType(TextBox).first, 'tashi');
      await tester.enterText(find.byType(TextBox).last, 'correct horse');
      await tester.ensureVisible(find.byType(MainButton));
      await tester.tap(find.byType(MainButton));
      await waitUntil(tester, () => home.evaluate().isNotEmpty);
      await letRequestsFinish(tester);
      await tester.pumpAndSettle();

      final names = find.text(_long, skipOffstage: false);
      expect(names, findsNWidgets(2));
      for (final name in [names.first, names.last]) {
        await tester.ensureVisible(name);
        await tester.pumpAndSettle();
        final lines = tester
            .renderObject<RenderParagraph>(
              find.descendant(of: name, matching: find.byType(RichText)),
            )
            .getBoxesForSelection(
              const TextSelection(baseOffset: 0, extentOffset: _long.length),
            )
            .map((box) => box.bottom)
            .toSet();
        expect(lines.length, greaterThan(1));
        final rows = await _rowsWithInk(tester, tester.getRect(name));
        for (final end in lines) {
          final edge = (end * tester.view.devicePixelRatio).round() - 1;
          expect(
            rows[min(edge, rows.length - 1)],
            isFalse,
            reason: 'Letters reach the next line',
          );
        }
      }
    });
  }

  // Cupertino's bar at the top is as high as its own letters need, and cuts off
  // the rest.
  for (final textScale in [1.0, 2.0]) {
    testWidgets('an iPhone shows page titles whole, with text $textScale times '
        'as large', (tester) async {
      // Low enough that the page scrolls.
      tester.view.physicalSize = const Size(390, 600) * 3;
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openSignInScreen(tester, language: 'bo');
      await tester.enterText(find.byType(TextBox).first, 'tashi');
      await tester.enterText(find.byType(TextBox).last, 'correct horse');
      await tester.ensureVisible(find.byType(MainButton));
      await tester.tap(find.byType(MainButton));
      await waitForHome(tester);

      Future<void> expectWhole(double top, double bottom) async {
        final rows = await _rowsWithInk(
          tester,
          Rect.fromLTRB(16, top, 374, bottom),
        );
        expect(rows.first, isFalse, reason: 'The vowels above are cut off');
        expect(rows.last, isFalse, reason: 'The letters below are cut off');
      }

      const barHeight = 44.0;
      final page = tester.getTopLeft(find.byType(Card).first).dy - 16;
      await expectWhole(barHeight, page);

      await tester.drag(
        find.bySubtype<CustomScrollView>(),
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      // Below the title, the bar ends with a line.
      await expectWhole(0, barHeight - 1);

      // A page that a tab leads to has the tab's name in its bar.
      await tester.tap(tabs.first);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(currentCourse));
      await tester.pumpAndSettle();
      await tester.tap(find.text(currentCourse));
      await tester.pumpAndSettle();
      expect(find.byType(NextPage), findsOneWidget);
      await expectWhole(0, barHeight - 1);
    }, variant: onIPhone);
  }
}

/// Whether the letters in [field] reach the first and last row of its pixels.
/// Letters that are whole end before that.
Future<({bool top, bool bottom})> _inkAtTheEdges(
  WidgetTester tester,
  Finder field,
) async {
  final rows = await _rowsWithInk(tester, tester.getRect(field));
  return (top: rows.first, bottom: rows.last);
}

/// For each row of pixels in [place], whether there is part of a letter in it.
Future<List<bool>> _rowsWithInk(WidgetTester tester, Rect place) async {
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
  final rows = [for (var y = 0; y < height; y++) hasInk(y)];
  // Otherwise there is nothing to see, and the test proves nothing.
  expect(rows, contains(true));
  return rows;
}
