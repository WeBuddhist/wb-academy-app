import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:wb_academy/core/go_on_button.dart';
import 'package:wb_academy/core/parts/buttons.dart';
import 'package:wb_academy/core/problem_card.dart';
import 'package:wb_academy/lesson/lesson_screen.dart';

import '../auth/sign_in_steps.dart';
import '../both_phones.dart';
import '../course/course_steps.dart';
import '../fake_accounts.dart';
import '../fake_contents.dart';
import '../fake_lms.dart';
import '../fake_web_view.dart';
import '../open_app.dart';
import '../wait_for.dart';
import 'lesson_steps.dart';

/// How far the learner is in a video, on the phone and on the server.
void main() {
  late Directory files;
  late FakeLms lms;
  late FakeAccounts accounts;
  late FakeContents contents;
  late FakeBlock talk;
  FakeVideo video() => FakeWebView.current.video!;

  setUp(() async {
    files = useNewPhone();
    accounts = FakeAccounts();
    contents = accounts.contents;
    talk = FakeBlock.video('The talk', youTube: 'aB3-_xYz012');
    beginWith(contents, talk);
    lms = await FakeLms.start();
    lms.answer = accounts.answer;
  });

  group('counts as watched', () {
    /// Lists the videos of the course. One more keeps the section open, which
    /// closes when it is completed.
    Future<void> expectInList(WidgetTester tester) async {
      await choose(tester, 'Content');
      await choose(tester, 'Videos');
      expect(doneMark('The talk'), findsOneWidget);
      expect(doneMark('More'), findsNothing);
    }

    void addVideo() => contents.sections.first.parts.first.parts.add(
      FakeBlock.unit('More', [FakeBlock.video('More')]),
    );

    /// What the app told the server.
    List<String> reported() => contents.reported;

    testWidgets('once it is past 80%', (tester) async {
      await openTalk(tester);
      video().play(80);
      await letRequestsFinish(tester);
      expect(reported(), isEmpty);
      expect(completedMark, findsNothing);

      video().play(80.25);
      await letRequestsFinish(tester);
      await tester.pumpAndSettle();
      expect(reported(), [contents.idOf(talk)]);
      expect(completedMark, findsOneWidget);

      video().play(99);
      video().end();
      video().play(85);
      await letRequestsFinish(tester);
      expect(reported(), hasLength(1));
    }, variant: bothPhones);

    testWidgets('also for the course', (tester) async {
      addVideo();
      await openTalk(tester);
      video().play(90);
      await letRequestsFinish(tester);
      await tapAndWait(tester, find.byType(GoBack));
      await expectInList(tester);
    });

    testWidgets('only once, also if it was watched before', (tester) async {
      talk.done = true;
      await openTalk(tester);
      video().play(90);
      await letRequestsFinish(tester);
      expect(reported(), isEmpty);
    });

    testWidgets('even if the server didn’t hear it at first', (tester) async {
      await openTalk(tester);
      contents.troubleWith = 'completion-batch';
      video().play(90);
      await letRequestsFinish(tester);
      // Nothing stops the learner.
      expect(completedMark, findsNothing);
      expect(find.byType(ProblemCard), findsNothing);

      contents.troubleWith = null;
      await tester.pump(const Duration(seconds: 10));
      await letRequestsFinish(tester);
      await tester.pumpAndSettle();
      expect(reported(), [contents.idOf(talk)]);
      expect(completedMark, findsOneWidget);
    });

    testWidgets('even if the server doesn’t take another one', (tester) async {
      final more = FakeBlock.video('More');
      contents.sections.first.parts.first.parts.insert(
        1,
        FakeBlock.unit('More', [more]),
      );
      contents.refuses = talk;
      await openTalk(tester);
      video().play(90);
      await press(tester, 'Next');
      video().play(90);
      await letRequestsFinish(tester);
      await tester.pumpAndSettle();
      expect(reported(), [contents.idOf(more)]);
    });

    testWidgets('also if the learner has left by then', (tester) async {
      addVideo();
      await openTalk(tester);
      final held = contents.holdsReports = Completer();
      video().play(90);
      await tapWhileHeldBack(tester, find.byType(GoBack));
      held.complete();
      await letRequestsFinish(tester);
      await tester.pumpAndSettle();
      await expectInList(tester);
    });
  });

  group('goes on from where the learner stopped', () {
    testWidgets('when they come back to the lesson', (tester) async {
      await openTalk(tester);
      video().play(42.5);
      await press(tester, 'Next');
      await press(tester, 'Prev');
      expect(video().start, 42.5);
    }, variant: bothPhones);

    testWidgets('also if it didn’t play any more then', (tester) async {
      await openTalk(tester);
      video()
        ..play(42.5)
        ..fail('other');
      await press(tester, 'Next');
      await press(tester, 'Prev');
      expect(video().start, 42.5);

      // And while it tries again.
      video()
        ..play(50)
        ..fail('offline');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Try Again'));
      await letRequestsFinish(tester);
      await press(tester, 'Next');
      await press(tester, 'Prev');
      expect(video().start, 50);
    });

    testWidgets('also after the app was closed', (tester) async {
      await openTalk(tester);
      video().play(42.5);
      // The phone can end an app that isn't on the screen without telling it.
      leaveAndComeBack(tester);
      await letRequestsFinish(tester);

      await openApp(tester, 'staging');
      await waitForLearn(tester);
      await pressCard(tester);
      await letRequestsFinish(tester);
      await press(tester, 'Start Course');
      expect(video().start, 42.5);
    });

    for (final (version, tables) in [
      // Before the app knew any places.
      (1, [_answers]),
      // Without what video was in the lesson.
      (
        2,
        [
          _answers,
          'CREATE TABLE "kept_video_places" ("video" TEXT NOT NULL, "position" '
              'INTEGER NOT NULL, "duration" INTEGER NOT NULL, PRIMARY KEY '
              '("video"));',
          "INSERT INTO kept_video_places VALUES ('a lesson', 5000, 90000);",
        ],
      ),
    ]) {
      testWidgets('also in an app with database $version', (tester) async {
        final folder = Directory('${files.path}/support')..createSync();
        final database = sqlite3.open('${folder.path}/wb_academy.sqlite');
        tables.forEach(database.execute);
        database
          ..userVersion = version
          ..close();
        await openTalk(tester);
        video().play(42.5);
        await press(tester, 'Next');
        await tapAndWait(tester, find.byType(GoBack));
        await tapAndWait(tester, find.byType(GoBack));
        await pressCard(tester);
        await letRequestsFinish(tester);
        await press(tester, 'Start Course');
        expect(video().start, 42.5);
      });
    }

    testWidgets('but from the start after its end', (tester) async {
      await openTalk(tester);
      video().play(99);
      video().end();
      await press(tester, 'Next');
      await press(tester, 'Prev');
      expect(video().start, 0);
    });

    testWidgets('but not in another video that staff put there', (
      tester,
    ) async {
      await openTalk(tester);
      video().play(600, length: 900);
      await press(tester, 'Next');
      await tapAndWait(tester, find.byType(GoBack));
      await tapAndWait(tester, find.byType(GoBack));

      talk.youTube = 'shorter-one';
      await pressCard(tester);
      await letRequestsFinish(tester);
      await press(tester, 'Start Course');
      expect(video().id, 'shorter-one');
      expect(video().start, 0);
      video().arrive();
      await tester.pumpAndSettle();

      // Nor does its picture say that they watched some of it.
      await tapAndWait(tester, find.byType(GoBack));
      await choose(tester, 'Content');
      await choose(tester, 'Videos');
      expect(
        find.descendant(
          of: listed('The talk'),
          matching: find.byType(LinearProgressIndicator),
        ),
        findsNothing,
      );
    });

    testWidgets('but not where someone else did', (tester) async {
      await openTalk(tester);
      video().play(42.5);
      // The server ends the sign-in while the video plays.
      accounts
        ..expireToken()
        ..forgetsLearner = true;
      video().play(90);
      // The app first deletes what it kept for the learner.
      await waitUntil(
        tester,
        () => find.byType(LessonScreen).evaluate().isEmpty,
      );
      await tester.pumpAndSettle();
      expect(find.byType(LessonScreen), findsNothing);

      accounts.forgetsLearner = false;
      await signIn(tester);
      await waitForLearn(tester);
      await pressCard(tester);
      await letRequestsFinish(tester);
      await tapAndWait(tester, find.byType(GoOnButton));
      expect(video().start, 0);
    });
  });
}

/// The table that each version of the app's database has.
const _answers =
    'CREATE TABLE "kept_answers" ("address" TEXT NOT NULL, "answer" TEXT NOT '
    'NULL, PRIMARY KEY ("address"));';
