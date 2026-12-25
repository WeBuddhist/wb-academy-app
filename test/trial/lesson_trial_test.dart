import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wb_academy/core/settings/app_settings.dart';
import 'package:wb_academy/trial/trial_app.dart';

import '../fake_lms.dart';
import '../wait_for.dart';
import 'fake_open_edx.dart';
import 'fake_web_view.dart';

void main() {
  late FakeLms lms;
  late FakeOpenEdx openEdx;
  late FakeWebView webView;

  setUp(() async {
    lms = await FakeLms.start();
    openEdx = FakeOpenEdx(Uri.parse('https://staging.sherab.org'));
    lms.answer = openEdx.answer;
    webView = FakeWebView.install();
  });

  Future<void> signIn(
    WidgetTester tester, {
    String password = 'correct horse',
  }) async {
    startLessonTrial(AppSettings.forVersion('staging'));
    await tester.pump(Duration.zero);
    await tester.enterText(find.byType(TextField).first, 'tashi@example.org');
    await tester.enterText(find.byType(TextField).last, password);
    await tester.tap(find.text('Sign in'));
  }

  Future<void> openCourse(WidgetTester tester) async {
    await signIn(tester);
    await waitFor(tester, 'Meditation');
    await tester.tap(find.text('Meditation'));
    await waitFor(tester, 'Introduction');
  }

  Future<void> openLesson(WidgetTester tester, String title) async {
    final before = webView.opened.length;
    await tester.tap(find.text(title));
    // The loading circle never settles, so give the screen time to slide in.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await waitUntil(tester, () => webView.opened.length > before);
  }

  /// Lets the app deal with what the page just said.
  Future<void> listen(WidgetTester tester) => tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );

  final intro = block('html', 'intro');
  final prayer = block('multilingual_text', 'prayer');

  testWidgets('signs in the way Open edX needs for lesson pages', (
    tester,
  ) async {
    await signIn(tester);
    await waitFor(tester, 'Meditation');

    expect(openEdx.tokenRequests, [
      {
        'grant_type': 'password',
        'client_id': 't4wl2xIDtveBhbB7uqSMGZ2EwTPpx6MEFGAgPyra',
        'username': 'tashi@example.org',
        'password': 'correct horse',
        'token_type': 'jwt',
        'asymmetric_jwt': 'true',
      },
    ]);
  });

  testWidgets('says when the password is wrong', (tester) async {
    await signIn(tester, password: 'wrong');

    await waitFor(tester, 'Wrong email or password');
  });

  testWidgets("doesn't blame the password when the server refuses the app", (
    tester,
  ) async {
    openEdx.refusesApp = true;
    await signIn(tester);

    await waitFor(
      tester,
      'The server refused this app: unsupported_grant_type',
    );
  });

  testWidgets('says when there is no internet', (tester) async {
    lms.online = false;

    await signIn(tester);

    await waitFor(tester, "Can't reach staging.sherab.org");
  });

  testWidgets('lists each lesson once, by kind', (tester) async {
    await openCourse(tester);

    expect(find.text('Prayer'), findsOneWidget);
    expect(find.textContaining('Prayer in'), findsNothing);
    expect(find.text('Question'), findsOneWidget);
    expect(find.text('Question pool'), findsNothing);
    // Video is the next trial.
    expect(find.text('Talk'), findsNothing);
    for (final kind in [
      'html',
      'multilingual_text',
      'problem, from library_content',
    ]) {
      expect(find.text(kind), findsOneWidget);
    }
  });

  testWidgets('gives the page the web sign-in before opening it', (
    tester,
  ) async {
    await openCourse(tester);
    await openLesson(tester, 'Introduction');

    expect(webView.calls, [
      'script',
      'cookie https://staging.sherab.org',
      'open https://staging.sherab.org/xblock/$intro',
    ]);
    // Only the session, exactly as written. The page makes its own csrftoken,
    // and a new one would break the lesson that is already open.
    expect(webView.cookies, [openEdx.sessionCookie(1)]);
  });

  testWidgets('keeps the web sign-in for the next lesson', (tester) async {
    await openCourse(tester);
    await openLesson(tester, 'Introduction');
    webView.showLesson();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await openLesson(tester, 'Prayer');

    expect(webView.opened, hasLength(2));
    expect(openEdx.webSessions, 1);
  });

  testWidgets('counts a lesson as complete once, and asks the server too', (
    tester,
  ) async {
    await openCourse(tester);
    await openLesson(tester, 'Prayer');
    webView.showLesson();
    await tester.pump();
    expect(find.text('Not complete yet'), findsOneWidget);

    // The page reports the lesson and the translation on screen.
    openEdx.completed.add(prayer);
    webView
      ..sendRequest(prayer)
      ..sendRequest(block('html', 'tibetan'));

    await waitFor(tester, 'Complete. The server agrees.');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Completed once. The server agrees.'), findsOneWidget);
  });

  testWidgets('shows when the server does not agree', (tester) async {
    await openCourse(tester);
    await openLesson(tester, 'Introduction');
    webView
      ..showLesson()
      ..sendRequest(intro);

    await waitFor(tester, "Complete here, but not on the server.");
  });

  testWidgets("another lesson's request doesn't complete this one", (
    tester,
  ) async {
    await openCourse(tester);
    await openLesson(tester, 'Introduction');
    webView
      ..showLesson()
      ..sendRequest(prayer)
      ..sendRequest(intro, handler: 'other', completes: false);
    await tester.pump();

    expect(find.text('Not complete yet'), findsOneWidget);
  });

  testWidgets('renews a lost web sign-in before showing the lesson', (
    tester,
  ) async {
    await openCourse(tester);
    await openLesson(tester, 'Introduction');
    expect(find.text('Opening the lesson…'), findsOneWidget);

    webView.showNotFound();
    await waitUntil(tester, () => webView.opened.length == 2);
    expect(find.text('Opening the lesson…'), findsOneWidget);
    expect(webView.cookies.last, openEdx.sessionCookie(2));

    webView.showLesson();
    await tester.pump();
    expect(find.text('Not complete yet'), findsOneWidget);
  });

  testWidgets('gives up after one try when a lesson really is missing', (
    tester,
  ) async {
    await openCourse(tester);
    await openLesson(tester, 'Introduction');
    webView.showNotFound();
    await waitUntil(tester, () => webView.opened.length == 2);
    webView.showNotFound();
    await listen(tester);
    await tester.pump();

    expect(find.text("The server didn't show this lesson."), findsOneWidget);
    expect(webView.opened, hasLength(2));
    expect(openEdx.webSessions, 2);
  });

  testWidgets('renews a sign-in lost while reading, without reloading', (
    tester,
  ) async {
    await openCourse(tester);
    await openLesson(tester, 'Introduction');
    webView
      ..showLesson()
      ..say({'type': 'signedOut'});

    await waitUntil(tester, () => webView.calls.last.startsWith('run'));

    expect(webView.calls.last, 'run wbLesson.signedInAgain()');
    expect(webView.cookies.last, openEdx.sessionCookie(2));
    expect(webView.opened, hasLength(1));
  });

  testWidgets('renews when the page is sent to sign in on another site', (
    tester,
  ) async {
    await openCourse(tester);
    await openLesson(tester, 'Introduction');

    final allowed = webView.goTo('https://apps.staging.sherab.org/authn/login');
    // An iPhone reports the stopped move as an error.
    webView.failToLoad(code: 102);
    expect(await allowed, isFalse);
    await waitUntil(tester, () => webView.opened.length == 2);
    webView.showLesson();
    await tester.pump();

    expect(find.text('Not complete yet'), findsOneWidget);
  });

  testWidgets('says when the page fails to load, until it does', (
    tester,
  ) async {
    await openCourse(tester);
    await openLesson(tester, 'Introduction');
    webView.failToLoad(code: -1009);
    await tester.pump();
    expect(find.text("The page didn't load."), findsOneWidget);

    webView.showLesson();
    await tester.pump();
    expect(find.text('Not complete yet'), findsOneWidget);
  });

  testWidgets('links never replace an open lesson or renew its sign-in', (
    tester,
  ) async {
    await openCourse(tester);
    await openLesson(tester, 'Introduction');
    webView.showLesson();

    expect(await webView.goTo('https://example.org/'), isFalse);
    expect(await webView.goTo('https://staging.sherab.org/about'), isFalse);
    expect(
      await webView.goTo('https://staging.sherab.org/xblock/$intro#end'),
      isTrue,
    );
    expect(openEdx.webSessions, 1);
  });

  testWidgets('stops the page when the learner leaves', (tester) async {
    // It would go on, and could count as viewed after they left.
    await openCourse(tester);
    await openLesson(tester, 'Introduction');
    webView.showLesson();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(webView.calls.last, 'open about:blank');
  });

  testWidgets('says when the server had the lesson as complete already', (
    tester,
  ) async {
    openEdx.completed.add(intro);
    await openCourse(tester);
    await openLesson(tester, 'Introduction');
    webView.showLesson();
    await tester.pump();

    expect(find.text('Was already complete'), findsOneWidget);
  });

  testWidgets('each opening of a lesson is a new result', (tester) async {
    await openCourse(tester);
    await openLesson(tester, 'Introduction');
    openEdx.completed.add(intro);
    webView
      ..showLesson()
      ..sendRequest(intro);
    await waitFor(tester, 'Complete. The server agrees.');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await openLesson(tester, 'Introduction');
    webView.showLesson();
    await tester.pump();

    expect(find.text('Complete. The server agrees.'), findsNothing);
  });

  testWidgets("renews the app's own sign-in when it has expired", (
    tester,
  ) async {
    await openCourse(tester);
    openEdx.expireToken();
    await openLesson(tester, 'Introduction');

    expect(webView.opened, hasLength(1));
    expect(openEdx.tokenRequests.last, {
      'grant_type': 'refresh_token',
      'client_id': 't4wl2xIDtveBhbB7uqSMGZ2EwTPpx6MEFGAgPyra',
      'refresh_token': 'refresh-1',
      'token_type': 'jwt',
      // Without this, lesson pages stop working an hour after signing in.
      'asymmetric_jwt': 'true',
    });
  });

  testWidgets('says when the server no longer knows the learner', (
    tester,
  ) async {
    await openCourse(tester);
    openEdx
      ..expireToken()
      ..forgetsLearner = true;
    await tester.tap(find.text('Introduction'));

    await waitFor(tester, 'Your sign-in ended. Start the trial again.');
  });

  testWidgets('the results can be copied, without the password or tokens', (
    tester,
  ) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    await openCourse(tester);
    await openLesson(tester, 'Introduction');
    openEdx.completed.add(intro);
    webView
      ..showLesson()
      ..sendRequest(intro);
    await waitFor(tester, 'Complete. The server agrees.');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Copy the results'));
    await tester.pump();

    expect(
      copied,
      contains('html, Introduction: Completed once. The server agrees.'),
    );
    expect(copied, contains('publish_completion 200'));
    for (final secret in ['tashi', 'correct horse', 'session1', 'refresh-1']) {
      expect(copied, isNot(contains(secret)));
    }
  });

  test('is never part of the version learners get', () {
    expect(
      () => startLessonTrial(AppSettings.forVersion('production')),
      throwsArgumentError,
    );
  });
}
