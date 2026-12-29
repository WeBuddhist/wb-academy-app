import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wb_academy/l10n/texts.dart';

import '../open_app.dart';
import '../wait_for.dart';
import 'field.dart';

/// What the app says to the learner of `FakeAccounts` once they are signed in.
const greeting = 'Hello, Tashi Dolma བཀྲ་ཤིས།';

/// Opens the staging app and goes to the sign-in screen, on a phone in
/// [language] if the test gives one.
Future<void> openSignInScreen(WidgetTester tester, {String? language}) async {
  if (language != null) {
    tester.platformDispatcher.localesTestValue = [Locale(language)];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  }
  await openApp(tester, 'staging');
  await waitFor(tester, 'Server connected');
  final texts = lookupTexts(Locale(language ?? 'en'));
  final button = find.text(texts.coreSignInLogInBtn);
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

/// Fills in the sign-in screen and sends it.
Future<void> signIn(
  WidgetTester tester, {
  String username = 'tashi',
  String password = 'correct horse',
}) async {
  await tester.enterText(field('Email or username'), username);
  await tester.enterText(field('Password'), password);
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
