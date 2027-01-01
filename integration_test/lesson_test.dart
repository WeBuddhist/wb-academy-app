import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:wb_academy/core/parts/buttons.dart';
import 'package:wb_academy/video/file_player.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../test/both_phones.dart' show iconAction;
import '../test/fake_accounts.dart';
import '../test/fake_contents.dart';
import '../test/fake_courses.dart' show currentCourse;
import '../test/lesson/lesson_steps.dart';
import 'film.dart';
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
      if (await answerFilm(request) || await pages.answer(request)) return;
      await accounts.answer(request);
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

    // What the learner wrote is saved before they go on.
    await waitOnPhoneUntil(tester, () => showsPage);
    pages.next = Does.write;
    await waitOnPhoneUntil(tester, () => pages.next == null);
    await tester.pump(const Duration(milliseconds: 500));
    expect(pages.asked, isNot(contains('POST save_submission 200')));
    await tester.tap(find.text('Next'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(onLesson('Two'), findsOneWidget);
    await waitOnPhone(tester, onLesson('Three'), because: pages.asked);
    expect(pages.asked, contains('POST save_submission 200'));

    // The page works on when nobody sees it, and tells that a mark counts.
    await tester.tap(find.text('Prev'));
    await waitOnPhone(tester, onLesson('Two'));
    await waitOnPhoneUntil(tester, () => showsPage);
    final grade = pages.holds = Completer();
    pages.next = Does.mark;
    await waitOnPhoneUntil(tester, () => pages.isHolding);
    await tester.tap(find.text('Next'));
    await waitOnPhone(tester, onLesson('Three'));
    await tester.pump(const Duration(seconds: 2));
    grade.complete();
    pages.holds = null;
    await waitOnPhoneUntil(tester, () => !pages.isHolding);
    // Much sooner than when the app gives up on that page.
    await tester.pump(const Duration(seconds: 3));
    await tester.tap(find.text('Prev'));
    await waitOnPhone(tester, onLesson('Two'));
    expect(completedMark, findsOneWidget, reason: '${pages.asked}');
    await tester.tap(find.text('Next'));
    await waitOnPhone(tester, onLesson('Three'));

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

  /// [line] of a transcript, once the video says it.
  Finder spokenLine(String line) => find.ancestor(
    of: find.text(line),
    matching: find.byWidgetPredicate(
      (it) => it is Semantics && it.properties.selected == true,
    ),
  );

  testWidgets('a learner watches a video of our own', (tester) async {
    final film = FakeBlock.video(
      'A film',
      youTube: null,
      file: '/film.mp4',
      transcripts: {
        'en':
            '1\n00:00:01,000 --> 00:00:09,000\nIt begins.\n\n'
            '2\n00:00:11,000 --> 00:00:20,000\nSoon after.\n\n'
            '3\n00:00:25,000 --> 00:00:28,000\nMuch later.\n\n'
            '4\n00:00:28,000 --> 00:00:30,000\nLater still.\n',
      },
    );
    final (accounts, _) = await openCourseWith(tester, [film]);
    Future<void> waitForLine(String line) =>
        waitOnPhone(tester, spokenLine(line));

    /// Presses a button on the video, which goes after a while.
    Future<void> pressOnVideo(String label) async {
      final button = iconAction(label).hitTestable();
      if (button.evaluate().isEmpty) {
        final player = tester.getRect(find.byType(FilePlayer));
        await tester.tapAt(player.topLeft + const Offset(20, 20));
        await tester.pump(const Duration(milliseconds: 300));
      }
      await tester.tap(button);
      await tester.pump(const Duration(milliseconds: 500));
    }

    // It starts by itself.
    await tester.tap(find.text('Start Course'));
    await waitForLine('It begins.');
    await pressOnVideo('Pause');
    await pressOnVideo('Forward 10 seconds');
    await waitForLine('Soon after.');
    await tester.pump(const Duration(seconds: 4));
    expect(spokenLine('Soon after.'), findsOneWidget);

    // Twice as fast, and sideways.
    await pressOnVideo('Playback speed');
    await tester.pumpAndSettle();
    await tester.tap(find.text('2×'));
    await tester.pumpAndSettle();
    await pressOnVideo('Full screen');
    bool isSideways() => tester.view.physicalSize.aspectRatio > 1;
    await waitOnPhoneUntil(tester, isSideways);
    expect(isSideways(), isTrue);
    await tester.pumpAndSettle();
    await pressOnVideo('Play');
    await tester.pump(const Duration(seconds: 2));
    await pressOnVideo('Pause');
    await pressOnVideo('Exit full screen');
    await waitOnPhoneUntil(tester, () => !isSideways());
    expect(isSideways(), isFalse);
    await tester.pumpAndSettle();

    // It goes on from where the learner stopped.
    await tester.tap(find.text('Much later.'));
    await waitForLine('Much later.');
    await tester.tap(find.byType(GoBack));
    await waitOnPhone(tester, find.text('Start Course'));
    await tester.tap(find.text('Start Course'));
    await waitForLine('Later still.');
    expect(accounts.contents.reported, isEmpty);
    await waitOnPhone(tester, completedMark);

    // It begins again after its end.
    await waitOnPhone(tester, iconAction('Play').hitTestable());
    await pressOnVideo('Play');
    await waitForLine('It begins.');

    for (var page = 0; page < 2; page++) {
      await tester.tap(find.byType(GoBack));
      await tester.pumpAndSettle();
    }
    await logOutOnPhone(tester);
  });

  // This needs the internet. An iPhone simulator plays only some videos, and often
  // gets stuck when one begins in the middle.
  testWidgets('a learner watches a video', skip: !Platform.isAndroid, (
    tester,
  ) async {
    final (accounts, _) = await openCourseWith(tester, [
      // From a course, three minutes long.
      FakeBlock.video(
        'A film',
        youTube: 'APamat8joWI',
        transcripts: {
          'en':
              '1\n00:00:01,000 --> 00:00:09,000\nIt begins.\n\n'
              '2\n00:00:40,000 --> 00:00:44,000\nMuch later.\n\n'
              '3\n00:00:44,000 --> 00:00:49,000\nLater still.\n',
        },
      ),
    ]);
    Future<void> waitForLine(String line) =>
        waitOnPhone(tester, spokenLine(line));

    // It starts by itself.
    await tester.tap(find.text('Start Course'));
    await waitForLine('It begins.');
    await tester.tap(find.text('Much later.'));
    await waitForLine('Later still.');

    // It goes on from there.
    await tester.tap(find.text('Much later.'));
    await waitForLine('Much later.');
    await tester.tap(find.byType(GoBack));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start Course'));
    await waitForLine('Later still.');
    expect(accounts.contents.reported, isEmpty);

    for (var page = 0; page < 2; page++) {
      await tester.tap(find.byType(GoBack));
      await tester.pumpAndSettle();
    }
    await logOutOnPhone(tester);
  });

  // An iPhone's web view does this by itself.
  testWidgets('a learner adds files to a lesson', skip: !Platform.isAndroid, (
    tester,
  ) async {
    final (_, pages) = await openCourseWith(tester, [
      FakeBlock.other('openassessment'),
    ]);
    pages.reads = false;
    final file = File('${Directory.systemTemp.path}/lotus.png');
    await file.writeAsString('A lotus');
    addTearDown(file.delete);

    // Only the phone's own picker is a pretend one. It covers the app.
    const native = MethodChannel('wb_academy/web_pages');
    final messenger = tester.binding.defaultBinaryMessenger;
    final asked = <Object?>[];
    var chosen = <String>[];
    messenger.setMockMethodCallHandler(native, (call) async {
      if (call.method != 'chooseFiles') {
        return MethodChannel(
          native.name,
          native.codec,
          messenger.delegate,
        ).invokeMethod<Object>(call.method, call.arguments);
      }
      asked.add(call.arguments);
      return chosen;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(native, null));

    await tester.tap(find.text('Start Course'));
    await waitOnPhone(tester, onLesson('One'));
    await waitOnPhoneUntil(tester, () => showsPage);
    final page = find.byType(WebViewWidget);
    Future<String> run(String script) async =>
        '${await tester.widget<WebViewWidget>(page).platform.params.controller.runJavaScriptReturningResult(script)}';

    /// Presses the button of the page, as a finger does.
    Future<void> pressButton() async {
      final asks = asked.length;
      final place = jsonDecode(
        await run('''
(() => {
  const button = document.querySelector("input[type='file']").getBoundingClientRect();
  return [button.x + 20, button.y + button.height / 2];
})()'''),
      ) as List;
      await tester.tapAt(
        tester.getTopLeft(page) +
            Offset((place[0] as num).toDouble(), (place[1] as num).toDouble()),
      );
      await waitOnPhoneUntil(tester, () => asked.length > asks);
      await tester.pump(const Duration(seconds: 1));
    }

    // The learner changes their mind, and the button still works after that.
    await pressButton();
    expect(asked, [
      {
        'types': ['.png', '.pdf'],
        'several': true,
      },
    ]);
    expect(
      await run("document.querySelector('input[type=file]').files.length"),
      '0',
    );

    chosen = [file.uri.toString()];
    await pressButton();
    expect(asked, hasLength(2));
    expect(
      await run("document.querySelector('input[type=file]').files[0]?.name"),
      contains('lotus.png'),
    );

    // It isn't uploaded yet, so it would be lost.
    await tester.tap(find.byType(GoBack));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leave'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(GoBack));
    await tester.pumpAndSettle();
    await logOutOnPhone(tester);
  });
}
