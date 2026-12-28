import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../open_app.dart';
import '../wait_for.dart';

/// What the app says to the learner of `FakeAccounts` once they are signed in.
const greeting = 'Hello, Tashi Dolma བཀྲ་ཤིས།';

/// Opens the staging app and goes to the sign-in screen.
Future<void> openSignInScreen(WidgetTester tester) async {
  await openApp(tester, 'staging');
  await waitFor(tester, 'Server connected');
  await tester.ensureVisible(find.text('Sign in'));
  await tester.tap(find.text('Sign in'));
  await tester.pumpAndSettle();
}

/// Fills in the sign-in screen and sends it.
Future<void> signIn(
  WidgetTester tester, {
  String username = 'tashi',
  String password = 'correct horse',
}) async {
  await tester.enterText(
    find.widgetWithText(TextField, 'Email or username'),
    username,
  );
  await tester.enterText(find.widgetWithText(TextField, 'Password'), password);
  await tester.ensureVisible(find.widgetWithText(FilledButton, 'Sign in'));
  await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
  await tester.pump();
}

/// Waits until the learner is signed in and the app has nothing left to ask.
Future<void> waitForHome(WidgetTester tester) async {
  await waitFor(tester, greeting);
  await letRequestsFinish(tester);
  expect(find.text(greeting), findsOneWidget);
}
