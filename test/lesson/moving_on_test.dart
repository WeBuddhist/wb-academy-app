import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:wb_academy/core/parts/buttons.dart';
import 'package:wb_academy/core/parts/wait.dart';
import 'package:wb_academy/lesson/lesson_screen.dart';

import '../both_phones.dart';
import '../course/course_steps.dart';
import '../fake_accounts.dart';
import '../fake_browser.dart';
import '../fake_contents.dart';
import '../fake_lms.dart';
import '../fake_web_view.dart';
import '../open_app.dart';
import '../voice_over.dart';
import '../wait_for.dart';
import 'lesson_steps.dart';

/// The way from one lesson to the next, and what stands in for those that the
/// app can't show.
void main() {
  late FakeAccounts accounts;
  late FakeContents contents;
  late FakeBlock first, second, talk, locked, later;

  setUp(() async {
    useNewPhone();
    accounts = FakeAccounts();
    contents = accounts.contents;
    first = FakeBlock.text(name: 'Verse one');
    second = FakeBlock.text(name: 'Verse two');
    talk = FakeBlock.discussion();
    final start = FakeBlock.subsection('Getting started', [
      FakeBlock.unit('The verses', [first, second]),
      FakeBlock.unit('Still empty', []),
      FakeBlock.unit('Talk about it', [talk]),
    ]);
    locked = FakeBlock.subsection('Going further', lockedBy: start, [
      FakeBlock.unit('Behind the lock', [FakeBlock.text()]),
    ]);
    later = FakeBlock.text();
    contents
      ..sections = [
        FakeBlock.section('Week 1', [
          start,
          FakeBlock.subsection('Nothing yet', []),
          locked,
        ]),
        FakeBlock.section('Week 2', [
          FakeBlock.subsection('Looking back', [
            FakeBlock.unit('One more verse', [later]),
          ]),
        ]),
      ]
      ..last = null;
    (await FakeLms.start()).answer = accounts.answer;
  });

  /// Opens [unit] from the page of its [subsection].
  Future<void> openUnitIn(
    WidgetTester tester,
    String subsection,
    String unit,
  ) async {
    await openContent(tester);
    await choose(tester, subsection);
    await press(tester, unit);
  }

  testWidgets('goes through a unit, and past one that is empty', (
    tester,
  ) async {
    useVoiceOver(tester);
    await openCourse(tester);
    await press(tester, 'Start Course');
    expect(onLesson('The verses'), findsOneWidget);
    expect(onLesson('Verse one'), findsOneWidget);
    expect(onLesson('1 of 2'), findsOneWidget);
    expect(find.text('Prev'), findsNothing);
    announced(tester);

    await press(tester, 'Next');
    expect(onLesson('Verse two'), findsOneWidget);
    expect(onLesson('2 of 2'), findsOneWidget);
    expect(announced(tester), ['The verses, Verse two, 2 of 2']);
    expect(openedPages, [pageOf(accounts, first), pageOf(accounts, second)]);
    // The page before has stopped.
    expect(FakeWebView.current.opened, contains('about:blank'));

    await press(tester, 'Next');
    expect(onLesson('Talk about it'), findsOneWidget);
    // A unit with one lesson doesn't count it.
    expect(onLesson('1 of 1'), findsNothing);
    expect(onLesson('Discussion'), findsNothing);
    expect(find.text('Next'), findsNothing);

    await press(tester, 'Prev');
    expect(onLesson('Verse two'), findsOneWidget);
  }, variant: bothPhones);

  group('at the end of a subsection', () {
    const notAll =
        "You've reached the end of “Getting started”. Some of it isn't "
        'completed yet.';

    testWidgets('says that all of it is completed', (tester) async {
      first.done = second.done = true;
      contents.last = second;
      await openUnitIn(tester, 'Getting started', 'Talk about it');
      await press(tester, 'Finish');
      expect(find.text('Good job!'), findsOneWidget);
      expect(find.text("You've completed “Getting started”."), findsOneWidget);
      await press(tester, 'Next section');
      expect(onLesson('Behind the lock'), findsOneWidget);
    }, variant: bothPhones);

    testWidgets('says that some of it is not', (tester) async {
      await openUnitIn(tester, 'Getting started', 'Talk about it');
      await press(tester, 'Finish');
      expect(find.text(notAll), findsOneWidget);
      expect(find.text('Good job!'), findsNothing);

      await press(tester, 'Back to outline');
      expect(onLesson('Talk about it'), findsNothing);
      expect(find.text('Still empty').hitTestable(), findsOneWidget);
    }, variant: bothPhones);

    testWidgets('leads to what to complete before a locked one', (
      tester,
    ) async {
      locked.isLocked = true;
      await openUnitIn(tester, 'Getting started', 'Talk about it');
      await press(tester, 'Finish');
      await press(tester, 'Next section');
      expect(
        find.text(
          'You must complete “Getting started” to access this content.',
        ),
        findsOneWidget,
      );
      expect(onLesson('Talk about it'), findsNothing);
    });

    testWidgets('has nothing to go on to at the end of the course', (
      tester,
    ) async {
      await openUnitIn(tester, 'Looking back', 'One more verse');
      await press(tester, 'Finish');
      expect(find.text('Back to outline'), findsOneWidget);
      expect(find.text('Next section'), findsNothing);
    });
  });

  testWidgets("Android's screen reader says where the learner goes", (
    tester,
  ) async {
    useTalkBack(tester);
    await openCourse(tester);
    await press(tester, 'Start Course');
    SemanticsFinder saidOf(String words) => find.semantics.byPredicate(
      (it) => it.label.contains(words) && it.flagsCollection.isLiveRegion,
    );
    // It reads a page that opens by itself.
    expect(saidOf('The verses'), findsNothing);
    expect(saidOf('Verse one'), findsNothing);

    await press(tester, 'Next');
    expect(saidOf('The verses'), findsOne);
    expect(saidOf('Verse two'), findsOne);
    expect(saidOf('2 of 2'), findsOne);

    await press(tester, 'Next');
    expect(saidOf('Talk about it'), findsOne);
  });

  testWidgets('goes back past a locked subsection', (tester) async {
    locked.isLocked = true;
    await openUnitIn(tester, 'Looking back', 'One more verse');
    await press(tester, 'Prev');
    expect(onLesson('Talk about it'), findsOneWidget);
  });

  testWidgets('goes on at the lesson that was the last', (tester) async {
    first.done = second.done = true;
    contents.last = second;
    await openCourse(tester);
    await press(tester, 'Resume Course');
    expect(onLesson('2 of 2'), findsOneWidget);
    expect(completedMark, findsOneWidget);
  });

  testWidgets('goes on there from the Learn tab too', (tester) async {
    first.done = second.done = true;
    contents.last = second;
    await openCourse(tester);
    // Only now does the server have an id for it.
    accounts.courses.current!['course_status'] = {
      'last_visited_block_id': contents.idOf(second),
      'last_visited_unit_display_name': 'The verses',
    };
    await tapAndWait(tester, find.byType(GoBack));
    await press(tester, 'Resume Course');
    expect(onLesson('2 of 2'), findsOneWidget);

    // The course is below it, and stays when the learner comes back.
    await tapAndWait(tester, find.byType(GoBack));
    expect(find.text('Content'), findsOneWidget);
    leaveAndComeBack(tester);
    await letRequestsFinish(tester);
    expect(find.text('Content').hitTestable(), findsOneWidget);
  });

  testWidgets('begins at the first unit with something in it', (tester) async {
    contents.sections.first.parts.first.parts.insert(
      0,
      FakeBlock.unit('Not written yet', []),
    );
    await openCourse(tester);
    await press(tester, 'Start Course');
    expect(onLesson('The verses'), findsOneWidget);
  });

  group('to a subsection that was locked', () {
    setUp(() {
      locked.isLocked = true;
      first.done = second.done = true;
      contents.last = second;
    });

    /// Opens the last lesson before it, and the window at its end.
    Future<void> openEnd(WidgetTester tester) async {
      await openUnitIn(tester, 'Getting started', 'Talk about it');
      await press(tester, 'Finish');
    }

    testWidgets('asks the server whether it still is', (tester) async {
      await openEnd(tester);
      // The learner completed the rest on the website.
      locked.isLocked = false;
      await press(tester, 'Next section');
      expect(onLesson('Behind the lock'), findsOneWidget);
    });

    testWidgets('says that the app is busy meanwhile', (tester) async {
      await openEnd(tester);
      contents.holdsContents = Completer();
      locked.isLocked = false;
      await tapWhileHeldBack(tester, find.text('Next section'));
      expect(onLesson('Talk about it'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(MainButton),
          matching: find.byType(Wait),
        ),
        findsOneWidget,
      );
      contents.holdsContents!.complete();
      await letRequestsFinish(tester);
      await tester.pumpAndSettle();
      expect(onLesson('Behind the lock'), findsOneWidget);
    });

    testWidgets('stays with a learner who goes back meanwhile', (tester) async {
      await openEnd(tester);
      contents.holdsContents = Completer();
      locked.isLocked = false;
      await tapWhileHeldBack(tester, find.text('Next section'));
      await tapWhileHeldBack(tester, find.byType(GoBack));
      contents.holdsContents!.complete();
      await letRequestsFinish(tester);
      await tester.pumpAndSettle();
      expect(find.byType(LessonScreen), findsNothing);
      expect(find.text('Getting started').hitTestable(), findsOneWidget);
    });

    testWidgets('says what to complete first without an answer', (
      tester,
    ) async {
      await openEnd(tester);
      contents.troubleWith = 'course_info';
      await press(tester, 'Next section');
      expect(find.textContaining('You must complete'), findsOneWidget);
    });
  });

  testWidgets('has no mark on a discussion before the learner did anything', (
    tester,
  ) async {
    await openUnitIn(tester, 'Getting started', 'Talk about it');
    expect(completedMark, findsNothing);
    await press(tester, 'Prev');
    await completeLesson(tester, accounts, second);
    await press(tester, 'Next');
    expect(onLesson('Talk about it'), findsOneWidget);
    expect(completedMark, findsOneWidget);
  });

  testWidgets('a video in the list opens as the lesson that it is', (
    tester,
  ) async {
    contents.sections.last.parts.single.parts.single.parts.add(
      FakeBlock.video('Reading aloud'),
    );
    await openContent(tester, 'Videos');
    await press(tester, 'Reading aloud');
    expect(onLesson('One more verse'), findsOneWidget);
    expect(onLesson('2 of 2'), findsOneWidget);
  });

  testWidgets('what a library gives the learner is a lesson each', (
    tester,
  ) async {
    contents.sections.last.parts.single.parts.single.parts
      ..clear()
      ..add(
        FakeBlock.library([
          FakeBlock.text(name: 'From the library'),
          FakeBlock.text(),
          FakeBlock.text(),
        ]),
      );
    await openUnitIn(tester, 'Looking back', 'One more verse');
    expect(onLesson('From the library'), findsOneWidget);
    expect(onLesson('1 of 3'), findsOneWidget);
    expect(showsPage, isTrue);
  });

  testWidgets('a unit with very many lessons fits', (tester) async {
    contents.sections.last.parts.single.parts.single.parts.addAll([
      for (var i = 2; i <= 40; i++) FakeBlock.text(),
    ]);
    await openUnitIn(tester, 'Looking back', 'One more verse');
    expect(onLesson('1 of 40'), findsOneWidget);
  });

  testWidgets('says so if staff took the lesson away', (tester) async {
    await openUnitIn(tester, 'Looking back', 'One more verse');
    contents.sections.last.parts.clear();
    leaveAndComeBack(tester);
    await letRequestsFinish(tester);
    expect(
      find.text('No course content is currently available.'),
      findsOneWidget,
    );
  });

  group('what the app cannot show', () {
    const message = "This interactive component isn't available on mobile";

    testWidgets('opens in the browser', (tester) async {
      final browser = FakeBrowser.install();
      await openUnitIn(tester, 'Getting started', 'Talk about it');
      expect(find.text(message), findsOneWidget);
      expect(openedPages, isEmpty);
      await press(tester, 'Open in browser');
      expect(browser.opened, [
        'https://staging.sherab.org/courses/course-v1:Demo/jump_to/'
            '${contents.idOf(talk)}',
      ]);
    }, variant: bothPhones);

    testWidgets('an exam with a time limit counts as one', (tester) async {
      contents.sections.add(
        FakeBlock.section('Week 3', [
          FakeBlock.subsection('The exam', isTimed: true, [
            FakeBlock.unit('Part one', [FakeBlock.text(), FakeBlock.text()]),
            FakeBlock.unit('Part two', [FakeBlock.text()]),
          ]),
        ]),
      );
      await openUnitIn(tester, 'Looking back', 'One more verse');
      await press(tester, 'Finish');
      await press(tester, 'Next section');
      expect(onLesson('The exam'), findsOneWidget);
      expect(find.text(message), findsOneWidget);
      expect(find.text('Finish'), findsOneWidget);
    });
  });
}
