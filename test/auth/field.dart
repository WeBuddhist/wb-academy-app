import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wb_academy/auth/form_parts.dart';

/// The field to type in that is called [label].
Finder field(String label) => find.descendant(
  of: find.widgetWithText(Labelled, label),
  matching: find.byType(TextField),
);

/// What is typed in the field called [label].
String textIn(WidgetTester tester, String label) =>
    tester.widget<TextField>(field(label)).controller!.text;
