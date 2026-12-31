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

  /// Opens the course on this phone, with a unit for each of [lessons]: "One",
  /// "Two" and "Three".
  Future<(FakeAccounts, LessonPages)> openCourseWith(
    WidgetTester tester,
    List<FakeBlock> lessons,
  ) async {
    final accounts = FakeAccounts();
    accounts.contents
      ..sections = [
        FakeBlock.section('Week 1', [
          FakeBlock.subsection('Getting started', [
            for (final (i, lesson) in lessons.indexed)
              FakeBlock.unit(['One', 'Two', 'Three'][i], [lesson]),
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
    return (accounts, pages);
  }

  testWidgets('a learner reads lessons, also when a sign-in is lost', (
    tester,
  ) async {
    final (accounts, pages) = await openCourseWith(tester, [
      for (var i = 0; i < 3; i++) FakeBlock.text(),
    ]);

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
    await waitOnPhoneUntil(tester, () => showsPage);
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
    await waitOnPhoneUntil(tester, () => pages.isHolding);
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

  testWidgets('a learner answers lessons, also when an answer gets lost', (
    tester,
  ) async {
    final (_, pages) = await openCourseWith(tester, [
      FakeBlock.problem(),
      FakeBlock.other('openassessment'),
      FakeBlock.other('poll'),
    ]);
    pages.reads = false;
    const leaving = 'Leave without submitting?';

    // Until the answer is submitted, the app asks whoever leaves.
    await tester.tap(find.text('Start Course'));
    await waitOnPhone(tester, onLesson('One'));
    await waitOnPhoneUntil(tester, () => showsPage);
    pages.next = Does.answer;
    await waitOnPhoneUntil(tester, () => pages.next == null);
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text(leaving), findsOneWidget);
    await tester.tap(find.text('Stay'));
    await tester.pumpAndSettle();

    // The page itself says nothing when that goes wrong.
    pages
      ..failsToGrade = true
      ..next = Does.submit;
    await waitOnPhone(
      tester,
      find.textContaining('Something went wrong'),
      because: pages.asked,
    );
    await closeMessage(tester);
    expect(completedMark, findsNothing);
    pages
      ..failsToGrade = false
      ..next = Does.submit;
    await waitOnPhone(tester, completedMark, because: pages.asked);
    // On Android, the message is over it for a moment.
    final next = find.text('Next').hitTestable();
    await waitOnPhone(tester, next);
    await tester.tap(next);
    await waitOnPhone(tester, onLesson('Two'));
    expect(find.text(leaving), findsNothing);

    // What the learner wrote is saved, though the page is out of sight.
    await waitOnPhoneUntil(tester, () => showsPage);
    pages.next = Does.write;
    await waitOnPhoneUntil(tester, () => pages.next == null);
    expect(pages.asked, isNot(contains('POST save_submission 200')));
    await tester.tap(find.text('Next'));
    await waitOnPhone(tester, onLesson('Three'));
    await waitOnPhoneUntil(
      tester,
      () => pages.asked.contains('POST save_submission 200'),
    );
    expect(pages.asked, contains('POST save_submission 200'));

    // A window of the page is one of the app.
    await waitOnPhoneUntil(tester, () => showsPage);
    pages.next = Does.voteAgain;
    await waitOnPhone(
      tester,
      find.text('You have already voted in this poll.'),
    );
    await closeMessage(tester);

    for (var page = 0; page < 2; page++) {
      await tester.tap(find.byType(GoBack));
      await tester.pumpAndSettle();
    }
    await logOutOnPhone(tester);
  });
}
