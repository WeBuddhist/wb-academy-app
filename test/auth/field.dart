import 'package:flutter_test/flutter_test.dart';
import 'package:wb_academy/core/parts/boxes.dart';

/// The box to type in that is called [label].
Finder field(String label) => find.byWidgetPredicate(
  (it) => it is TextBox && it.label == label,
  description: 'the box "$label"',
);

/// What is typed in the box called [label].
String textIn(WidgetTester tester, String label) =>
    tester.widget<TextBox>(field(label)).controller.text;
