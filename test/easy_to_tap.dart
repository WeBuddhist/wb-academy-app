import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Everything that can be tapped is large enough, and has a name that a screen
/// reader can say.
///
/// Looks at the screen as one long page, because something half scrolled away
/// measures smaller than it is.
Future<void> expectEasyToTap(WidgetTester tester) async {
  final screen = tester.view.physicalSize;
  tester.view.physicalSize = Size(screen.width, 6000);
  await tester.pumpAndSettle();
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  tester.view.physicalSize = screen;
  await tester.pumpAndSettle();
}
