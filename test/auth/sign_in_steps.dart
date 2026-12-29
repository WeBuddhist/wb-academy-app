import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wb_academy/core/parts/buttons.dart';
import 'package:wb_academy/core/parts/page_tabs.dart';
import 'package:wb_academy/l10n/texts.dart';

import '../open_app.dart';
import '../wait_for.dart';
import 'field.dart';

/// The learner of `FakeAccounts`, as the Profile tab names them.
const tashi = 'Tashi Dolma བཀྲ་ཤིས།';

/// The tabs, which only someone who is signed in sees.
final home = find.byType(PageTabs);

/// The names of the tabs, which open them.
final tabs = find.descendant(of: home, matching: find.byType(Text));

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
  await tester.ensureVisible(find.widgetWithText(MainButton, 'Sign in'));
  await tester.tap(find.widgetWithText(MainButton, 'Sign in'));
  await tester.pump();
}

/// Waits until [name] is signed in and the app has nothing left to ask. Then
/// opens the Profile tab, which says who it is.
Future<void> waitForHome(WidgetTester tester, {String name = tashi}) async {
  await waitUntil(tester, () => home.evaluate().isNotEmpty);
  await letRequestsFinish(tester);
  // On an iPhone, the page before is still sliding away.
  await tester.pumpAndSettle();
  await tester.tap(tabs.last);
  await tester.pumpAndSettle();
  // On a small phone with large text, it is further down the page.
  expect(find.text(name, skipOffstage: false), findsOneWidget);
}
