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

/// Fills in the sign-in screen, in any language, and sends it.
Future<void> signIn(
  WidgetTester tester, {
  String username = 'tashi',
  String password = 'correct horse',
}) async {
  final send = find.byType(MainButton);
  final texts = Texts.of(tester.element(send));
  await tester.enterText(
    field(texts.authorizationSignInEmailOrUsername),
    username,
  );
  await tester.enterText(field(texts.authorizationSignInPassword), password);
  await tester.ensureVisible(send);
  await tester.tap(send);
  await tester.pump();
}

/// Waits until someone is signed in and the app has nothing left to ask. It is
/// then on the Learn tab.
Future<void> waitForLearn(WidgetTester tester) async {
  await waitUntil(tester, () => home.evaluate().isNotEmpty);
  expect(home, findsOneWidget);
  await letRequestsFinish(tester);
  // On an iPhone, the page before is still sliding away.
  await tester.pumpAndSettle();
}

/// Goes from the Learn tab to the page with all courses, and waits until the app
/// has nothing left to ask.
Future<void> goToAllCourses(WidgetTester tester) async {
  final link = find.textContaining('View All Courses', skipOffstage: false);
  await tester.ensureVisible(link);
  await tester.pumpAndSettle();
  await tester.tap(link);
  await letRequestsFinish(tester);
  await tester.pumpAndSettle();
}

/// Waits as [waitForLearn] does. Then opens the Profile tab, which says that it
/// is [name] who is signed in.
Future<void> openProfile(WidgetTester tester, {String name = tashi}) async {
  await waitForLearn(tester);
  await tester.tap(tabs.last);
  await tester.pumpAndSettle();
  // On a small phone with large text, it is further down the page.
  expect(find.text(name, skipOffstage: false), findsOneWidget);
}

/// Presses the button on the profile page to log out, which the app then asks
/// about.
Future<void> askToLogOut(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Log out'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Log out'));
  await tester.pumpAndSettle();
}

/// Logs out from the profile page.
Future<void> logOut(WidgetTester tester) async {
  await askToLogOut(tester);
  expect(find.text('Are you sure you want to log out?'), findsOneWidget);
  await tester.tap(find.text('Log out').last);
  await tester.pump();
}
