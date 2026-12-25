import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wb_academy/core/settings/app_settings.dart';
import 'package:wb_academy/trial/trial_app.dart';

import '../test/trial/fake_open_edx.dart';

/// Runs the lesson trial with this phone's real web view, against a pretend
/// Open edX on the phone itself:
///
///     flutter test integration_test/lesson_trial_test.dart --flavor local
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late FakeOpenEdx openEdx;

  setUp(() async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    // This name always means "this device", and the local version may reach it
    // without encryption.
    final address = Uri.parse('http://local.openedx.io:${server.port}');
    openEdx = FakeOpenEdx(address);
    server.listen(openEdx.answer);
    addTearDown(() => server.close(force: true));
  });

  Future<void> waitFor(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 200 && finder.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(finder, findsOneWidget, reason: openEdx.pageRequests.join('\n'));
  }

  Future<void> open(WidgetTester tester, String title) async {
    startLessonTrial(
      AppSettings.forVersion('local', localServer: '${openEdx.address}'),
    );
    await waitFor(tester, find.text('Sign in'));
    await tester.enterText(find.byType(TextField).first, 'tashi');
    await tester.enterText(find.byType(TextField).last, 'correct horse');
    await tester.tap(find.text('Sign in'));
    await waitFor(tester, find.text('Meditation'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Meditation'));
    await waitFor(tester, find.text(title));
    await tester.pumpAndSettle();
    await tester.tap(find.text(title));
  }

  /// Opens the lesson that asks a question, ready for its answer.
  Future<void> openQuestion(WidgetTester tester) async {
    await open(tester, 'Question');
    await waitFor(tester, find.text('Not complete yet'));
    // The screen can still be sliding in.
    await tester.pumpAndSettle();
  }

  final agreed = find.text('Complete. The server agrees.');

  testWidgets('a request made while the page loads is not missed', (
    tester,
  ) async {
    await open(tester, 'Introduction');
    await waitFor(tester, agreed);

    expect(openEdx.pageRequests, [
      'GET page 200',
      'POST publish_completion 200',
    ]);
    expect(openEdx.webSessions, 1);
  });

  testWidgets('a lesson with translations is complete once', (tester) async {
    await open(tester, 'Prayer');
    await waitFor(tester, agreed);
  });

  Future<void> choose(WidgetTester tester, String test) async {
    await tester.tap(find.byTooltip('Test'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(test));
    await tester.pumpAndSettle();
  }

  // What the server answers to a page, and to a request from an open page.
  const waysToLoseTheSignIn = {
    'End the sign-in on the server': (page: 404, request: 403),
    'Remove the sign-in from the phone': (page: 404, request: 403),
    'Damage the sign-in': (page: 302, request: 401),
  };
  for (final MapEntry(key: way, value: answers)
      in waysToLoseTheSignIn.entries) {
    testWidgets('$way, then submit: the answer goes through', (tester) async {
      await openQuestion(tester);
      await choose(tester, way);
      openEdx.pageRequests.clear();
      openEdx.learnerSubmits = true;
      await waitFor(tester, agreed);

      expect(openEdx.pageRequests, [
        'POST xmodule_handler/problem_check ${answers.request}',
        'POST xmodule_handler/problem_check 200',
      ]);
      // The page never knew. It can hear its answer just after the app does.
      for (var i = 0; i < 50 && openEdx.heardByPages.isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(openEdx.heardByPages, ['xmodule_handler/problem_check%20200']);
    });

    testWidgets('$way, then open a lesson: it opens', (tester) async {
      await open(tester, 'Introduction');
      await waitFor(tester, agreed);
      await tester.pumpAndSettle();
      await choose(tester, way);
      await tester.pageBack();
      await tester.pumpAndSettle();
      openEdx.pageRequests.clear();
      await tester.tap(find.text('Prayer'));
      await waitFor(tester, agreed);

      expect(openEdx.webSessions, 2);
      expect(openEdx.pageRequests.take(2), [
        'GET page ${answers.page}',
        'GET page 200',
      ]);
    });
  }

  testWidgets('a page stops when the learner leaves it', (tester) async {
    await openQuestion(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();
    // The page stops a moment after its screen has gone.
    await tester.pump(const Duration(seconds: 1));
    openEdx.pageRequests.clear();
    openEdx.learnerSubmits = true;
    await tester.pump(const Duration(seconds: 2));

    expect(openEdx.pageRequests, isEmpty);
  });
}
