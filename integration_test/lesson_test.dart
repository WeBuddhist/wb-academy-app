import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:wb_academy/core/parts/buttons.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../test/fake_accounts.dart';
import '../test/fake_contents.dart';
import '../test/fake_courses.dart' show currentCourse;
import '../test/lesson/lesson_steps.dart';
import 'lesson_pages.dart';
import 'phone_steps.dart';

/// Reads lessons in this phone's real web view, against a pretend Open edX on
/// the phone itself:
///
///     make device_test
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a learner reads lessons, also when a sign-in is lost', (
    tester,
  ) async {
    final accounts = FakeAccounts();
    accounts.contents
      ..sections = [
        FakeBlock.section('Week 1', [
          FakeBlock.subsection('Getting started', [
            for (final name in ['One', 'Two', 'Three'])
              FakeBlock.unit(name, [FakeBlock.text()]),
          ]),
        ]),
      ]
      ..last = null;
    final pages = LessonPages(accounts);
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      if (!await pages.answer(request)) await accounts.answer(request);
    });
    addTearDown(() => server.close(force: true));
    accounts.contents.site = 'http://local.openedx.io:${server.port}';

    await openOnPhone(tester, server);
    await signInOnPhone(tester);
    await waitOnPhone(tester, find.text(currentCourse));
    await tester.tap(find.text(currentCourse));
    await waitOnPhone(tester, find.text('Start Course'));

    // The app hears a page that is quicker than any real one.
    await tester.tap(find.text('Start Course'));
    await waitOnPhone(tester, completedMark, because: pages.asked);
    expect(showsPage, isTrue);
    expect(pages.asked, ['GET page 200', 'POST publish_completion 200']);

    // The sign-in to the website is lost before a page opens.
    pages
      ..endSession()
      ..reads = false
      ..asked.clear();
    await tester.tap(find.text('Next'));
    await waitOnPhone(tester, onLesson('Two'));
    for (var i = 0; i < 100 && !showsPage; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(showsPage, isTrue, reason: '${pages.asked}');
    expect(pages.asked, ['GET page 404', 'GET page 200']);

    // It is lost while the page is open.
    pages
      ..endSession()
      ..reads = true
      ..asked.clear();
    await waitOnPhone(tester, completedMark, because: pages.asked);
    expect(pages.asked, [
      'POST publish_completion 403',
      'POST publish_completion 200',
    ]);
    expect(accounts.webSessions, hasLength(3));

    // A page stops when the learner leaves it.
    pages.reads = false;
    await tester.tap(find.text('Next'));
    await waitOnPhone(tester, onLesson('Three'));
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.byType(GoBack));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    pages
      ..reads = true
      ..asked.clear();
    await tester.pump(const Duration(seconds: 2));
    expect(pages.asked, isEmpty);

    // Unless it is still waiting for the server.
    final answer = pages.holds = Completer();
    await tester.tap(find.text('Resume Course'));
    await waitOnPhone(tester, onLesson('Two'));
    await tester.tap(find.text('Next'));
    await waitOnPhone(tester, onLesson('Three'));
    for (var i = 0; i < 100 && !pages.isHolding; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(completedMark, findsNothing);
    await tester.tap(find.byType(GoBack));
    await tester.pumpAndSettle();
    answer.complete();
    await waitOnPhone(tester, find.text('Three'), because: pages.asked);
    expect(pages.asked.last, 'POST publish_completion 200');

    // Nothing stays for whoever signs in next.
    await tester.tap(find.byType(GoBack));
    await tester.pumpAndSettle();
    await logOutOnPhone(tester);
    expect(await WebViewCookieManager().clearCookies(), isFalse);
  });
}
