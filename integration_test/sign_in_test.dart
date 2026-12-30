import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wb_academy/app.dart';
import 'package:wb_academy/core/parts/boxes.dart';
import 'package:wb_academy/core/parts/buttons.dart';
import 'package:wb_academy/core/settings/app_settings.dart';

import '../test/auth/sign_in_steps.dart' show home, tashi;
import '../test/fake_accounts.dart';
import '../test/fake_courses.dart' show currentCourse;

/// Signs in, chooses a theme and keeps the courses and what is in them with this
/// phone's real storage, against a pretend Open edX on the phone itself:
///
///     make device_test
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a learner signs in, stays signed in, and logs out', (
    tester,
  ) async {
    final accounts = FakeAccounts();
    var online = true;
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      if (online) return accounts.answer(request);
      (await request.response.detachSocket(writeHeaders: false)).destroy();
    });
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

    Future<void> openProfile() async {
      await waitFor(currentCourse);
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text(tashi), findsOneWidget);
    }

    await openApp();
    await waitFor('Server connected');
    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextBox).first, 'tashi');
    await tester.enterText(find.byType(TextBox).last, 'correct horse');
    await tester.ensureVisible(find.widgetWithText(MainButton, 'Sign in'));
    await tester.tap(find.widgetWithText(MainButton, 'Sign in'));
    await openProfile();

    Future<void> chooseTheme(String theme) async {
      await tester.tap(find.text('Theme'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(theme).last);
      await tester.pumpAndSettle();
    }

    await chooseTheme('Dark');
    accounts.expireToken();
    await openApp();
    await openProfile();
    expect(accounts.tokenRequests, hasLength(2));
    expect(find.text('Dark'), findsOneWidget);
    await chooseTheme('Same as phone');

    await openApp();
    await waitFor(currentCourse);
    Future<void> openCourse() async {
      await tester.tap(find.text(currentCourse));
      await waitFor('You have completed 25% of the course progress');
    }

    await openCourse();
    online = false;
    await openApp();
    await waitFor(currentCourse);
    await waitFor('Slow or no internet connection');
    await openCourse();
    await tester.tap(find.byType(GoBack));
    await tester.pumpAndSettle();
    online = true;

    await openProfile();
    await tester.ensureVisible(find.text('Log out'));
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log out').last);
    await waitFor('Server connected');

    await openApp();
    await waitFor('Server connected');
    expect(home, findsNothing);
  });
}
