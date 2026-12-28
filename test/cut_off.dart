import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Every text on the screen shows to its end, instead of stopping at "…". Only
/// the title in a bar at the top may stop, because it has one line.
void expectNothingCutOff(WidgetTester tester) {
  final titles = tester
      .renderObjectList<RenderParagraph>(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byType(RichText),
        ),
      )
      .toSet();
  final cutOff = [
    for (final text in tester.renderObjectList<RenderParagraph>(
      find.byType(RichText),
    ))
      if (text.didExceedMaxLines && !titles.contains(text))
        text.text.toPlainText(),
  ];
  expect(cutOff, isEmpty, reason: 'These texts are cut off');
}
