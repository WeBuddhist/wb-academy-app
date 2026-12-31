import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wb_academy/app.dart';
import 'package:wb_academy/core/parts/boxes.dart';
import 'package:wb_academy/core/parts/buttons.dart';
import 'package:wb_academy/core/settings/app_settings.dart';

import '../test/auth/sign_in_steps.dart' show tashi;

/// Opens the app from the beginning, with [server] on this phone as its Open
/// edX.
Future<void> openOnPhone(WidgetTester tester, HttpServer server) async {
  await tester.pumpWidget(const SizedBox());
  await startApp(
    // This name always means "this device", and the local version may reach it
    // without encryption.
    AppSettings.forVersion(
      'local',
      localServer: 'http://local.openedx.io:${server.port}',
    ),
  );
}

/// Gives the app and the server time until [done].
///
/// Gives up quietly, so follow it with an `expect` that explains the failure.
Future<void> waitOnPhoneUntil(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 200 && !done(); i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Gives the app and the server time until [finder] shows. [because] explains
/// why it didn't.
Future<void> waitOnPhone(
  WidgetTester tester,
  Finder finder, {
  Object? because,
}) async {
  await waitOnPhoneUntil(tester, () => finder.evaluate().isNotEmpty);
  await tester.pumpAndSettle();
  final shown = [
    for (final it in find.byType(RichText).hitTestable().evaluate())
      (it.widget as RichText).text.toPlainText(),
  ];
  expect(
    finder,
    findsOneWidget,
    reason: ['The phone shows: $shown', ?because].join('\n'),
  );
}

/// Signs in from the first screen.
Future<void> signInOnPhone(WidgetTester tester) async {
  await waitOnPhone(tester, find.text('Server connected'));
  await tester.ensureVisible(find.text('Sign in'));
  await tester.tap(find.text('Sign in'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextBox).first, 'tashi');
  await tester.enterText(find.byType(TextBox).last, 'correct horse');
  final button = find.widgetWithText(MainButton, 'Sign in');
  await tester.ensureVisible(button);
  await tester.tap(button);
}

/// Opens the Profile tab from the Learn tab, which must have loaded.
Future<void> openProfileOnPhone(WidgetTester tester) async {
  await tester.tap(find.text('Profile'));
  await tester.pumpAndSettle();
  expect(find.text(tashi), findsOneWidget);
}

/// Logs out from the Learn tab.
Future<void> logOutOnPhone(WidgetTester tester) async {
  await openProfileOnPhone(tester);
  await tester.ensureVisible(find.text('Log out'));
  await tester.tap(find.text('Log out'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Log out').last);
  await waitOnPhone(tester, find.text('Server connected'));
}
