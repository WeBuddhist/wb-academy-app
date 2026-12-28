import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wb_academy/app.dart';
import 'package:wb_academy/core/settings/app_settings.dart';

import '../test/auth/sign_in_steps.dart' show greeting;
import '../test/fake_accounts.dart';

/// Signs in and chooses a theme with this phone's real storage, against a pretend Open edX
/// on the phone itself:
///
///     flutter test integration_test/sign_in_test.dart --flavor local
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a learner signs in, stays signed in, and logs out', (
    tester,
  ) async {
    final accounts = FakeAccounts();
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen(accounts.answer);
    addTearDown(() => server.close(force: true));

    Future<void> openApp() async {
      await tester.pumpWidget(const SizedBox());
      await startApp(
        // This name always means "this device", and the local version may reach
        // it without encryption.
        AppSettings.forVersion(
          'local',
          localServer: 'http://local.openedx.io:${server.port}',
        ),
      );
    }

    Future<void> waitFor(String text) async {
      final finder = find.text(text);
      for (var i = 0; i < 200 && finder.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pumpAndSettle();
      expect(finder, findsOneWidget);
    }

    await openApp();
    await waitFor('Server connected');
    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'tashi');
    await tester.enterText(find.byType(TextField).last, 'correct horse');
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await waitFor(greeting);

    Future<void> chooseTheme(String theme) async {
      await tester.tap(find.text('Theme'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(theme).last);
      await tester.pumpAndSettle();
    }

    await chooseTheme('Dark');
    accounts.expireToken();
    await openApp();
    await waitFor(greeting);
    expect(accounts.tokenRequests, hasLength(2));
    expect(find.text('Dark'), findsOneWidget);
    await chooseTheme('Same as phone');

    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log out').last);
    await waitFor('Server connected');

    await openApp();
    await waitFor('Server connected');
    expect(find.text(greeting), findsNothing);
  });
}
