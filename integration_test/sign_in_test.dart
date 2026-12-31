import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:wb_academy/core/parts/buttons.dart';

import '../test/auth/sign_in_steps.dart' show home;
import '../test/fake_accounts.dart';
import '../test/fake_courses.dart' show currentCourse;
import 'phone_steps.dart';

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

    Future<void> openApp() => openOnPhone(tester, server);
    Future<void> waitFor(String text) => waitOnPhone(tester, find.text(text));
    Future<void> openProfile() async {
      await waitFor(currentCourse);
      await openProfileOnPhone(tester);
    }

    await openApp();
    await signInOnPhone(tester);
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

    await waitFor(currentCourse);
    await logOutOnPhone(tester);

    await openApp();
    await waitFor('Server connected');
    expect(home, findsNothing);
  });
}
