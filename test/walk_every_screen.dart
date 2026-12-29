import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wb_academy/l10n/texts.dart';

import 'fake_accounts.dart';
import 'fake_courses.dart' show currentCourse;
import 'fake_google.dart';
import 'fake_lms.dart';
import 'open_app.dart';
import 'wait_for.dart';

/// Tests every screen in every language, light and dark, on a [screen] of that
/// many points. [check] runs on each of them. Add each new screen to the walk
/// below.
void testEveryScreen(
  String description, {
  required Size screen,
  required double textScale,
  required Future<void> Function(WidgetTester) check,
}) {
  late FakeAccounts accounts;

  setUp(() async {
    useNewPhone();
    final lms = await FakeLms.start();
    accounts = FakeAccounts();
    _giveAssignments(accounts);
    lms.answer = accounts.answer;
    FakeGoogle.install().picks = (email: 'pema@example.org', name: 'Pema');
  });

  for (final locale in Texts.supportedLocales) {
    for (final brightness in Brightness.values) {
      testWidgets('$description, in "$locale", ${brightness.name}', (
        tester,
      ) async {
        tester.view.physicalSize = screen;
        tester.view.devicePixelRatio = 1;
        final phone = tester.platformDispatcher;
        phone.textScaleFactorTestValue = textScale;
        phone.platformBrightnessTestValue = brightness;
        phone.localesTestValue = [locale];
        addTearDown(tester.view.reset);
        addTearDown(phone.clearAllTestValues);

        await _walk(tester, lookupTexts(locale), accounts, check);
      });
    }
  }
}

/// Gives the current course assignments: one is next, and two are late.
void _giveAssignments(FakeAccounts accounts) {
  Map<String, Object?> due(String name, int days) => {
    'title': name,
    'date': DateTime.now().add(Duration(days: days)).toUtc().toIso8601String(),
    'complete': false,
  };
  accounts.courses.current!['course_assignments'] = {
    'past_assignments': [due('Homework 1', -5), due('Homework 2', -3)],
    'future_assignments': [
      due('སྦྱོང་ཚན་གསུམ་པ། བསྒྲུབས་རྒྱུད་སྒྲུབ་བརྒྱུད།', 4),
    ],
  };
}

Future<void> _walk(
  WidgetTester tester,
  Texts texts,
  FakeAccounts accounts,
  Future<void> Function(WidgetTester) checkScreen,
) async {
  Future<void> check() async {
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await checkScreen(tester);
  }

  Future<void> tap(Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await check();
  }

  // Only an iPhone offers Apple.
  debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
  await openApp(tester, 'staging');
  await waitFor(tester, 'Server connected');
  await tap(find.text(texts.coreSignInLogInBtn));
  expect(
    find.text(texts.authorizationContinueWithProvider('Apple')),
    findsOneWidget,
  );
  debugDefaultTargetPlatformOverride = null;

  await openApp(tester, 'staging');
  await waitFor(tester, 'Server connected');
  await check();

  await tap(find.byIcon(Icons.language));
  await tap(find.byIcon(Icons.check));

  // Creating an account.
  final create = find.text(texts.authorizationSignUpCreateAccountBtn);
  await tester.ensureVisible(create);
  await tester.tap(create);
  await waitUntil(tester, () => find.byType(TextField).evaluate().isNotEmpty);
  await check();
  await tap(find.text(texts.authorizationSignUpShowFields));
  await tap(find.byIcon(Icons.arrow_drop_down).first);
  await tap(find.byIcon(Icons.check));
  await tap(find.byType(FilledButton));
  expect(find.text(texts.authorizationSignUpMissing), findsNWidgets(4));
  await tap(find.byType(BackButton));

  // Creating an account with one from Google.
  await tap(find.text(texts.coreSignInLogInBtn));
  final google = find.text(texts.authorizationContinueWithProvider('Google'));
  await tester.ensureVisible(google);
  await tester.tap(google);
  await waitUntil(
    tester,
    () => find.text('pema@example.org').evaluate().isNotEmpty,
  );
  await check();
  await tester.enterText(find.byType(TextField).at(1), 'pema');
  await tester.ensureVisible(find.byType(FilledButton));
  await tester.tap(find.byType(FilledButton));
  await waitFor(tester, texts.authorizationSignUpAccountRefused('Google'));
  await check();
  await tap(find.byType(BackButton));

  await tap(find.text(texts.coreSignInLogInBtn));
  await tap(find.byType(FilledButton));
  expect(
    find.text(texts.authorizationSignInEnterEmailOrUsername),
    findsOneWidget,
  );

  // Asking for a new password.
  await tap(find.text(texts.authorizationSignInForgotPassBtn));
  await tap(find.byType(FilledButton));
  expect(
    find.text(texts.authorizationErrorInvalidEmailAddress),
    findsOneWidget,
  );
  await tester.enterText(find.byType(TextField), 'tashi@example.org');
  await tester.ensureVisible(find.byType(FilledButton));
  await tester.tap(find.byType(FilledButton));
  await waitFor(tester, texts.authorizationForgotCheckTitle);
  await check();
  await tap(find.byType(FilledButton));

  await tester.enterText(find.byType(TextField).first, 'tashi');
  await tester.enterText(find.byType(TextField).last, 'wrong');
  await tap(find.byIcon(Icons.visibility_outlined));
  await tester.ensureVisible(find.byType(FilledButton));
  await tester.tap(find.byType(FilledButton));
  await waitFor(tester, texts.coreErrorInvalidCredentials);
  await check();

  await tester.enterText(find.byType(TextField).last, 'correct horse');
  await tester.ensureVisible(find.byType(FilledButton));
  await tester.tap(find.byType(FilledButton));
  await waitUntil(
    tester,
    () => find.byType(NavigationBar).evaluate().isNotEmpty,
  );
  await letRequestsFinish(tester);
  await check();

  // The current course and the others.
  final course = find.text(currentCourse);
  await tap(course);
  await tap(find.byType(BackButton));
  await tester.scrollUntilVisible(
    find.text('testing audio'),
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await check();

  // The server has trouble.
  accounts.courses.trouble = 500;
  await openApp(tester, 'staging');
  await waitFor(tester, texts.coreErrorUnknownError);
  await letRequestsFinish(tester);
  await check();

  // No courses.
  accounts.courses
    ..trouble = null
    ..current = null
    ..others.clear();
  await openApp(tester, 'staging');
  await waitFor(tester, texts.dashboardEmptySubtitle);
  await letRequestsFinish(tester);
  await check();

  await tap(find.byType(NavigationDestination).last);
  expect(find.text('Tashi Dolma བཀྲ་ཤིས།'), findsOneWidget);

  await tester.ensureVisible(find.byIcon(Icons.info_outline));
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.info_outline));
  await waitFor(tester, 'Open edX translations');
  await check();
  await tap(find.widgetWithText(ListTile, 'Open edX translations'));
  // A phone shows one licence on a page of its own, a tablet beside the list.
  while (find.byType(BackButton).evaluate().isNotEmpty) {
    await tap(find.byType(BackButton));
  }

  await tap(find.byIcon(Icons.contrast));
  await tap(find.byIcon(Icons.check));

  await tap(find.text(texts.coreAlertLogout));
  await tap(find.text(texts.coreAlertCancel));
}
