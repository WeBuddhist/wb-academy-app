import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wb_academy/core/parts/buttons.dart';
import 'package:wb_academy/lesson/lesson_screen.dart';

import '../both_phones.dart';
import '../course/course_steps.dart';
import '../fake_accounts.dart';
import '../fake_browser.dart';
import '../fake_contents.dart';
import '../fake_lms.dart';
import '../fake_web_view.dart';
import '../open_app.dart';
import '../wait_for.dart';
import 'lesson_steps.dart';

/// Lessons that the learner answers: problems, polls, and what they write.
void main() {
  late FakeAccounts accounts;
  late FakeContents contents;
  late FakeBlock problem, text;
  late List<FakeBlock> lessons;
  FakeWebView web() => FakeWebView.current;

  setUp(() async {
    useNewPhone();
    accounts = FakeAccounts();
    contents = accounts.contents;
    problem = FakeBlock.problem();
    text = FakeBlock.text();
    lessons = [problem, text];
    contents
      ..sections = [
        FakeBlock.section('Week 1', [
          FakeBlock.subsection('Getting started', [
            FakeBlock.unit('Questions', lessons),
          ]),
        ]),
      ]
      ..last = null;
    (await FakeLms.start()).answer = accounts.answer;
  });

  Future<void> openProblem(WidgetTester tester) async {
    await openCourse(tester);
    await press(tester, 'Start Course');
  }

  for (final kind in [
    'problem',
    'openassessment',
    'drag-and-drop-v2',
    'poll',
    'survey',
  ]) {
    testWidgets('a lesson of the kind "$kind" opens in the app', (
      tester,
    ) async {
      lessons.first = FakeBlock.other(kind);
      await openProblem(tester);
      expect(openedPages, [pageOf(accounts, lessons.first)]);
      expect(showsPage, isTrue);
    });
  }

  testWidgets('a library beside other lessons is one page', (tester) async {
    lessons.first = FakeBlock.library([
      FakeBlock.problem(),
      FakeBlock.problem(),
    ]);
    await openProblem(tester);
    expect(onLesson('1 of 2'), findsOneWidget);
    expect(openedPages, [pageOf(accounts, lessons.first)]);
  });

  testWidgets('a problem bank is one page, also alone in its unit', (
    tester,
  ) async {
    lessons
      ..clear()
      ..add(FakeBlock.bank([FakeBlock.problem(), FakeBlock.problem()]));
    await openProblem(tester);
    expect(openedPages, [pageOf(accounts, lessons.single)]);
    expect(onLesson('1 of 2'), findsNothing);
  });

  testWidgets('a rare kind opens in the browser', (tester) async {
    final browser = FakeBrowser.install();
    lessons.first = FakeBlock.other('word_cloud');
    await openProblem(tester);
    expect(openedPages, isEmpty);
    await press(tester, 'Open in browser');
    expect(browser.opened.single, contains(contents.idOf(lessons.first)));
  });

  group('an answer that is not submitted', () {
    const title = 'Leave without submitting?';

    /// Expects that [leave] asks first, and does it only if they are sure.
    Future<void> expectAsks(
      WidgetTester tester,
      Future<void> Function() leave,
    ) async {
      web().fillIn();
      await tester.pumpAndSettle();
      await leave();
      expect(find.text(title), findsOneWidget);
      expect(
        find.text('Changes you have made will be discarded.'),
        findsOneWidget,
      );
      await press(tester, 'Stay');
      expect(find.text(title), findsNothing);
      expect(find.byType(LessonScreen), findsOneWidget);
      expect(openedPages, hasLength(1));

      await leave();
      await press(tester, 'Leave');
      expect(find.text(title), findsNothing);
    }

    testWidgets('makes "Next" ask first', (tester) async {
      await openProblem(tester);
      await expectAsks(tester, () => press(tester, 'Next'));
      expect(onLesson('2 of 2'), findsOneWidget);

      // That one has nothing to lose.
      await press(tester, 'Prev');
      expect(onLesson('1 of 2'), findsOneWidget);
    }, variant: bothPhones);

    testWidgets('makes the way back ask first', (tester) async {
      await openProblem(tester);
      await expectAsks(tester, () => tapAndWait(tester, find.byType(GoBack)));
      expect(find.byType(LessonScreen), findsNothing);
    }, variant: bothPhones);

    testWidgets("makes an Android phone's own way back ask first", (
      tester,
    ) async {
      await openProblem(tester);
      await expectAsks(tester, () async {
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      });
      expect(find.byType(LessonScreen), findsNothing);
    });

    testWidgets('makes what comes after "Finish" ask first', (tester) async {
      lessons.removeLast();
      await openProblem(tester);
      await expectAsks(tester, () async {
        // This window alone loses nothing.
        await press(tester, 'Finish');
        expect(find.text(title), findsNothing);
        await press(tester, 'Back to outline');
      });
      expect(find.byType(LessonScreen), findsNothing);
    });

    testWidgets('no longer does once it is submitted', (tester) async {
      await openProblem(tester);
      web()
        ..fillIn()
        ..arrive();
      await tester.pumpAndSettle();
      await press(tester, 'Next');
      expect(onLesson('2 of 2'), findsOneWidget);
    });

    testWidgets('no longer does when the page begins anew', (tester) async {
      await openProblem(tester);
      web()
        ..fillIn()
        ..crash();
      await letRequestsFinish(tester);
      await tapAndWait(tester, find.byType(GoBack));
      expect(find.byType(LessonScreen), findsNothing);
    });
  });

  group('an answer that is on its way', () {
    const title = 'Leave without submitting?';

    /// Opens the problem, where the learner submits an answer.
    Future<void> submitAnswer(WidgetTester tester) async {
      await openProblem(tester);
      web()
        ..fillIn()
        ..submit();
      await tester.pumpAndSettle();
    }

    testWidgets('holds up "Next" until it has arrived', (tester) async {
      await submitAnswer(tester);
      await tapWhileHeldBack(tester, find.text('Next'));
      expect(onLesson('1 of 2'), findsOneWidget);
      expect(find.text(title), findsNothing);

      web().arrive();
      await tester.pumpAndSettle();
      expect(onLesson('2 of 2'), findsOneWidget);
    }, variant: bothPhones);

    testWidgets('holds up the way back too', (tester) async {
      await submitAnswer(tester);
      await tapWhileHeldBack(tester, find.byType(GoBack));
      // Once more changes nothing.
      await tapWhileHeldBack(tester, find.byType(GoBack));
      expect(find.byType(LessonScreen), findsOneWidget);

      web().arrive();
      await letRequestsFinish(tester);
      await tester.pumpAndSettle();
      expect(find.byType(LessonScreen), findsNothing);
    }, variant: bothPhones);

    testWidgets('holds up "Finish", which then knows that it counts', (
      tester,
    ) async {
      lessons.removeLast();
      await submitAnswer(tester);
      await tapWhileHeldBack(tester, find.text('Finish'));
      expect(find.text('Back to outline'), findsNothing);

      contents.complete(problem);
      web()
        ..complete(contents.idOf(problem))
        ..arrive();
      await letRequestsFinish(tester);
      await tester.pumpAndSettle();
      expect(find.text('Good job!'), findsOneWidget);
    });

    testWidgets('keeps the learner there if it gets lost', (tester) async {
      await submitAnswer(tester);
      await tapWhileHeldBack(tester, find.text('Next'));
      web().lose();
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Slow or no internet connection'),
        findsOneWidget,
      );
      expect(find.text(title), findsNothing);
      await closeMessage(tester);
      expect(onLesson('1 of 2'), findsOneWidget);

      // On Android, the message is over the buttons for a moment.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await press(tester, 'Next');
      expect(find.text(title), findsOneWidget);
    }, variant: bothPhones);

    testWidgets('makes the app ask if only the page says that it is lost', (
      tester,
    ) async {
      await submitAnswer(tester);
      await tapWhileHeldBack(tester, find.text('Next'));
      web().lose(isToldByApp: false);
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
      await press(tester, 'Stay');
      expect(onLesson('1 of 2'), findsOneWidget);
    });

    testWidgets('makes the app ask after a while', (tester) async {
      await submitAnswer(tester);
      await tapWhileHeldBack(tester, find.text('Next'));
      await tester.pump(const Duration(seconds: 8));
      expect(find.text(title), findsNothing);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
      await press(tester, 'Leave');
      expect(onLesson('2 of 2'), findsOneWidget);
    });
  });

  group('an answer that does not reach the server', () {
    for (final (isOffline, words) in [
      (true, 'Slow or no internet connection'),
      (false, 'Something went wrong'),
    ]) {
      testWidgets('says "$words", and stays', (tester) async {
        await openProblem(tester);
        web().lose(isOffline: isOffline);
        await tester.pumpAndSettle();
        expect(find.textContaining(words), findsOneWidget);
        await closeMessage(tester);
        expect(showsPage, isTrue);
        expect(openedPages, hasLength(1));
      }, variant: bothPhones);
    }
  });

  group('a window of the page', () {
    testWidgets('says what the page says', (tester) async {
      await openProblem(tester);
      final isRead = web().alert('You have already voted in this poll.');
      await tester.pumpAndSettle();
      expect(find.text('You have already voted in this poll.'), findsOneWidget);
      await closeMessage(tester);
      await isRead;
    }, variant: bothPhones);

    testWidgets('asks what the page asks', (tester) async {
      await openProblem(tester);
      for (final (button, answer) in [('OK', true), ('Cancel', false)]) {
        final agrees = web().confirm('Remove the file?');
        await tester.pumpAndSettle();
        expect(find.text('Remove the file?'), findsOneWidget);
        await press(tester, button);
        expect(await agrees, answer);
      }
    }, variant: bothPhones);
  });

  group('while the server works out the grade', () {
    late FakeBlock locked;

    setUp(() {
      lessons.removeLast();
      locked = FakeBlock.subsection(
        'Going further',
        isLocked: true,
        lockedBy: contents.sections.first.parts.first,
        [
          FakeBlock.unit('Behind the lock', [FakeBlock.text()]),
        ],
      );
      contents.sections.first.parts.add(locked);
    });

    testWidgets('"Next section" waits for it', (tester) async {
      await openProblem(tester);
      await completeLesson(tester, accounts, problem);
      await letRequestsFinish(tester);
      await press(tester, 'Finish');
      await tapWhileHeldBack(tester, find.text('Next section'));
      expect(onLesson('Questions'), findsOneWidget);

      locked.isLocked = false;
      await tester.pump(const Duration(seconds: 2));
      await letRequestsFinish(tester);
      await tester.pumpAndSettle();
      expect(onLesson('Behind the lock'), findsOneWidget);
    });

    testWidgets('it asks about an answer that they give meanwhile', (
      tester,
    ) async {
      await openProblem(tester);
      await completeLesson(tester, accounts, problem);
      await letRequestsFinish(tester);
      await press(tester, 'Finish');
      await tapWhileHeldBack(tester, find.text('Next section'));
      web().fillIn();

      locked.isLocked = false;
      await tester.pump(const Duration(seconds: 2));
      await letRequestsFinish(tester);
      await tester.pumpAndSettle();
      await press(tester, 'Stay');
      expect(onLesson('Questions'), findsOneWidget);

      await press(tester, 'Finish');
      await press(tester, 'Next section');
      await press(tester, 'Leave');
      expect(onLesson('Behind the lock'), findsOneWidget);
    });

    testWidgets('it does not wait for ever', (tester) async {
      await openProblem(tester);
      await completeLesson(tester, accounts, problem);
      await letRequestsFinish(tester);
      await press(tester, 'Finish');
      await tapWhileHeldBack(tester, find.text('Next section'));
      for (var tries = 0; tries < 6; tries++) {
        await tester.pump(const Duration(seconds: 2));
        await letRequestsFinish(tester);
      }
      await tester.pumpAndSettle();
      expect(find.textContaining('You must complete'), findsOneWidget);
    });

    testWidgets('the app looks again by itself', (tester) async {
      await openProblem(tester);
      await completeLesson(tester, accounts, problem);
      await letRequestsFinish(tester);
      locked.isLocked = false;
      await tester.pump(const Duration(seconds: 10));
      await letRequestsFinish(tester);
      final asked = contents.asked.length;
      await press(tester, 'Finish');
      await press(tester, 'Next section');
      expect(onLesson('Behind the lock'), findsOneWidget);
      // It knew by then.
      expect(contents.asked, hasLength(asked));
    });

    testWidgets('a better second answer can open it too', (tester) async {
      problem.done = true;
      contents.last = problem;
      await openCourse(tester);
      await press(tester, 'Resume Course');
      await completeLesson(tester, accounts, problem);
      await letRequestsFinish(tester);
      await tester.pump(const Duration(seconds: 10));
      await letRequestsFinish(tester);

      await completeLesson(tester, accounts, problem);
      locked.isLocked = false;
      await tester.pump(const Duration(seconds: 10));
      await letRequestsFinish(tester);
      await press(tester, 'Finish');
      final asked = contents.asked.length;
      await press(tester, 'Next section');
      expect(onLesson('Behind the lock'), findsOneWidget);
      expect(contents.asked, hasLength(asked));
    });
  });

  testWidgets('has more space while the learner types', (tester) async {
    await openProblem(tester);
    expect(find.text('Next'), findsOneWidget);
    tester.view.viewInsets = const FakeViewPadding(bottom: 600);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(find.text('Next'), findsNothing);
    expect(showsPage, isTrue);

    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(find.text('Next'), findsOneWidget);
    // The page never began anew.
    expect(openedPages, hasLength(1));
  }, variant: bothPhones);

  testWidgets("has the text size of an iPhone. Android's sizes itself", (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openProblem(tester);
    expect(
      {...web().ran.where((it) => it.contains('setTextSize'))},
      defaultTargetPlatform == TargetPlatform.iOS
          ? {'wbLesson.setTextSize(1.3)'}
          : isEmpty,
    );
  }, variant: bothPhones);
}
