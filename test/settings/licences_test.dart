import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/sign_in_steps.dart';
import '../fake_accounts.dart';
import '../fake_lms.dart';
import '../open_app.dart';
import '../wait_for.dart';

void main() {
  testWidgets('the app credits the translations and says their version', (
    tester,
  ) async {
    useNewPhone();
    final lms = await FakeLms.start();
    lms.answer = FakeAccounts().answer;
    await openSignInScreen(tester);
    await signIn(tester);
    await waitForHome(tester);

    await tester.tap(find.text('Licenses'));
    await waitFor(tester, 'Open edX translations');
    await tester.pumpAndSettle();
    for (final font in ['DM Sans', 'Cormorant Garamond']) {
      expect(find.text(font), findsOneWidget);
    }
    await tester.tap(find.text('Open edX translations'));
    await tester.pumpAndSettle();

    final version = File('assets/licences/translations_version.txt')
        .readAsStringSync()
        .trim();
    expect(find.textContaining('CC BY-SA 4.0'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining(version),
      200,
      scrollable: find.byType(Scrollable).last,
    );
  });
}
