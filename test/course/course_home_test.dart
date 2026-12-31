import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:wb_academy/core/parts/buttons.dart';
import 'package:wb_academy/core/parts/notice_row.dart';
import 'package:wb_academy/core/problem_card.dart';

import '../both_phones.dart';
import '../fake_accounts.dart';
import '../fake_contents.dart';
import '../fake_courses.dart';
import '../fake_lms.dart';
import '../open_app.dart';
import '../wait_for.dart';
import 'course_steps.dart';

void main() {
  late FakeLms lms;
  late FakeCourses courses;
  late FakeContents contents;

  setUp(() async {
    useNewPhone();
    final accounts = FakeAccounts();
    lms = await FakeLms.start();
    lms.answer = accounts.answer;
    courses = accounts.courses;
    contents = accounts.contents;
  });

  group('how much of the course is completed', () {
    testWidgets('shows, with what comes next', (tester) async {
      await openCourse(tester);
      expect(contents.asked, [(courses.current!['course']! as Map)['id']]);
      expect(find.text('Course Completion'), findsOneWidget);
      // One of the four units.
      expect(
        find.text('You have completed 25% of the course progress'),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: row('Getting started'),
          matching: find.text('Week 1'),
        ),
        findsOneWidget,
      );
      await expectLeadsTo(tester, row('Getting started'), 'How to read');
    });

    testWidgets('is what the website says, which knows of more', (
      tester,
    ) async {
      contents.unreleased = 6;
      await openCourse(tester);
      expect(
        find.text('You have completed 10% of the course progress'),
        findsOneWidget,
      );
    });

    testWidgets('is what the app counts if the course has no page for it', (
      tester,
    ) async {
      contents
        ..troubleWith = 'progress'
        ..trouble = 404;
      await openCourse(tester);
      expect(
        find.text('You have completed 25% of the course progress'),
        findsOneWidget,
      );
      expect(find.text('Try Again'), findsNothing);
    });

    testWidgets('knows a text in several languages that the learner read', (
      tester,
    ) async {
      final read = FakeBlock.translated(done: true);
      contents
        ..sections = [
          FakeBlock.section('Week 1', [
            FakeBlock.subsection('Getting started', [
              FakeBlock.unit('Welcome', [read]),
            ]),
            FakeBlock.subsection('Going on', [
              FakeBlock.unit('How to read', [FakeBlock.translated()]),
            ]),
          ]),
        ]
        ..last = read
        ..troubleWith = 'progress'
        ..trouble = 404;
      await openCourse(tester);
      expect(
        find.text('You have completed 50% of the course progress'),
        findsOneWidget,
      );
      await expectLeadsTo(tester, row('Going on'), 'How to read');
    });

    testWidgets('shows at once if the course had no page for it last time', (
      tester,
    ) async {
      contents.grade = 0.4;
      final grade = find.textContaining('40%', skipOffstage: false);
      await openCourse(tester);
      expect(grade, findsOneWidget);
      Future<void> openAgain() async {
        await tester.tap(find.byType(GoBack));
        await tester.pumpAndSettle();
        await pressCard(tester);
        await letRequestsFinish(tester);
      }

      // Staff have taken it away since.
      contents
        ..troubleWith = 'progress'
        ..trouble = 404;
      await openAgain();
      await tester.pumpAndSettle();
      expect(grade, findsNothing);

      final holds = contents.holdsProgress = Completer();
      await openAgain();
      expect(
        find.text('You have completed 25% of the course progress'),
        findsOneWidget,
      );
      expect(grade, findsNothing);
      holds.complete();
      await letRequestsFinish(tester);
      await tester.pumpAndSettle();
    });

    testWidgets('nothing comes next once everything is done', (tester) async {
      contents.sections = [
        FakeBlock.section('Week 1', [
          FakeBlock.subsection('Getting started', [
            FakeBlock.unit('Welcome', [FakeBlock.text(done: true)]),
            // There is nothing to do in this one, whatever the server says.
            FakeBlock.unit('Talk to each other', [FakeBlock.discussion()]),
          ]),
        ]),
      ];
      await openCourse(tester);
      expect(
        find.text('You have completed 100% of the course progress'),
        findsOneWidget,
      );
      expect(find.byType(NoticeRow).hitTestable(), findsNothing);
    });
  });

  group('the button to go on', () {
    testWidgets('leads to where the learner completed something last', (
      tester,
    ) async {
      await openCourse(tester);
      final button = find.widgetWithText(MainButton, 'Resume Course');
      expect(
        find.descendant(of: button, matching: find.text('How to read')),
        findsOneWidget,
      );
      await expectLeadsTo(tester, button, 'How to read');
    });

    testWidgets('leads to the first unit if nothing is completed', (
      tester,
    ) async {
      contents
        ..sections = [
          FakeBlock.section('Week 1', [
            FakeBlock.subsection('Getting started', [
              FakeBlock.unit('Welcome', [FakeBlock.text()]),
              FakeBlock.unit('How to read', [FakeBlock.text()]),
            ]),
          ]),
        ]
        ..last = null;
      await openCourse(tester);
      await expectLeadsTo(
        tester,
        find.widgetWithText(MainButton, 'Start Course'),
        'Welcome',
      );
    });

    testWidgets('leads a new learner to the first unit, even without work', (
      tester,
    ) async {
      contents
        ..sections = [
          FakeBlock.section('Week 1', [
            FakeBlock.subsection('Getting started', [
              FakeBlock.unit('Say hello', [FakeBlock.discussion()]),
              FakeBlock.unit('How to read', [FakeBlock.text()]),
            ]),
          ]),
        ]
        ..last = null;
      await openCourse(tester);
      await expectLeadsTo(
        tester,
        find.widgetWithText(MainButton, 'Start Course'),
        'Say hello',
      );
    });

    testWidgets('leads on if staff took away what was completed last', (
      tester,
    ) async {
      contents.last = FakeBlock.text(done: true);
      await openCourse(tester);
      await expectLeadsTo(
        tester,
        find.widgetWithText(MainButton, 'Resume Course'),
        'How to read',
      );
    });

    testWidgets('finds what is inside something else in a unit', (
      tester,
    ) async {
      final question = FakeBlock.problem(done: true);
      contents
        ..sections = [
          FakeBlock.section('Week 1', [
            FakeBlock.subsection('Getting started', [
              FakeBlock.unit('Welcome', [FakeBlock.text()]),
              FakeBlock.unit('A few questions', [
                FakeBlock.bank([question, FakeBlock.problem()]),
              ]),
            ]),
          ]),
        ]
        ..last = question;
      await openCourse(tester);
      await expectLeadsTo(
        tester,
        find.widgetWithText(MainButton, 'Resume Course'),
        'A few questions',
      );
    });
  });

  testWidgets('a course with nothing in it says so', (tester) async {
    contents.sections = [];
    contents.last = null;
    await openCourse(tester);
    expect(
      find.text('No course content is currently available.'),
      findsOneWidget,
    );
    expect(find.byType(MainButton), findsNothing);
    expect(find.text('Course Completion'), findsNothing);
  });

  testWidgets('a course without units yet still says what it has', (
    tester,
  ) async {
    contents
      ..sections = [
        FakeBlock.section('Week 1', [
          FakeBlock.subsection('Essay', kind: 'Homework', []),
        ]),
      ]
      ..last = null;
    await openCourse(tester);
    expect(find.byType(MainButton), findsNothing);
    expect(onScreen('Course Completion'), findsOneWidget);
    expect(
      onScreen('No course content is currently available.'),
      findsOneWidget,
    );
    await nextCard(tester);
    expect(onScreen('No videos available for this course.'), findsOneWidget);
    await nextCard(tester);
    expect(onScreen('0 of 1 assignments completed'), findsOneWidget);
  });

  group('a course that has ended', () {
    setUp(
      () =>
          (courses.current!['course']! as Map)['end'] = '2026-12-20T00:00:00Z',
    );

    testWidgets('says so, and what the learner can still do', (tester) async {
      await openCourse(tester);
      expect(
        find.text(
          'This course has ended. You can still see the lessons, but most '
          'problems no longer take answers.',
        ),
        findsOneWidget,
      );
      await expectLeadsTo(
        tester,
        find.widgetWithText(MainButton, 'Resume Course'),
        'How to read',
      );
    });

    testWidgets('asks for no assignment any more', (tester) async {
      contents.sections = [
        homework([
          (name: 'Homework 1', days: null, done: true),
          (name: 'Homework 2', days: -30, done: false),
        ]),
      ];
      await openCourse(tester);
      await nextCard(tester);
      await nextCard(tester);
      expect(onScreen('1 of 2 assignments completed'), findsOneWidget);
      expect(find.text('Past due'), findsNothing);
      expect(find.text('Next Assignment'), findsNothing);
      expect(row('Homework 2'), findsNothing);
    });
  });

  testWidgets('a course that goes on says nothing about its end', (
    tester,
  ) async {
    (courses.current!['course']! as Map)['end'] = '2099-12-20T00:00:00Z';
    await openCourse(tester);
    expect(find.textContaining('This course has ended'), findsNothing);
  });

  testWidgets('a course that cannot be opened says why, and asks for nothing', (
    tester,
  ) async {
    courses.others = [FakeCourses.toBegin('The Long Path')];
    await openLearn(tester);
    await tester.tap(find.text('The Long Path'));
    await tester.pumpAndSettle();
    expect(find.text("This course hasn't started yet."), findsOneWidget);
    expect(find.text('Content'), findsNothing);
    expect(contents.asked, isEmpty);
  });

  group('without the newest answer', () {
    const offline = 'Slow or no internet connection';
    const outline = 'Please wait';
    const quarter = 'You have completed 25% of the course progress';

    testWidgets('a course that was open before shows as it was', (
      tester,
    ) async {
      contents.grade = 0.4;
      await openCourse(tester);
      await tester.tap(find.byType(GoBack));
      await tester.pumpAndSettle();
      lms.online = false;
      await pressCard(tester);
      await waitFor(tester, offline);
      await tester.pumpAndSettle();
      expect(find.text(quarter), findsOneWidget);
      for (var i = 0; i < 3; i++) {
        await nextCard(tester);
      }
      expect(onScreen('Current Overall Weighted Grade: 40%'), findsOneWidget);
    });

    testWidgets('a new course says why it shows nothing, until it can', (
      tester,
    ) async {
      contents
        ..troubleWith = 'blocks'
        ..trouble = 500;
      await openCourse(tester);
      expect(find.text('Try Again'), findsOneWidget);
      expect(find.byType(MainButton), findsNothing);
      expect(find.bySemanticsLabel(outline), findsNothing);

      contents.troubleWith = null;
      await tester.tap(find.text('Try Again'));
      await letRequestsFinish(tester);
      await tester.pumpAndSettle();
      expect(find.text(quarter), findsOneWidget);
      expect(find.text('Try Again'), findsNothing);
    });

    testWidgets('the rest shows if only the results are missing', (
      tester,
    ) async {
      contents
        ..troubleWith = 'progress'
        ..trouble = 500;
      await openCourse(tester);
      expect(find.text('Try Again'), findsOneWidget);
      expect(find.text(quarter), findsOneWidget);
      expect(find.widgetWithText(MainButton, 'Resume Course'), findsOneWidget);

      // Why stays there while the app tries again, or the page would jump.
      final why = find.byType(ProblemCard);
      final holds = contents.holdsProgress = Completer();
      await tester.tap(find.text('Try Again'));
      await letRequestsFinish(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(why, findsOneWidget);
      contents.troubleWith = null;
      holds.complete();
      await letRequestsFinish(tester);
      await tester.pumpAndSettle();
      expect(why, findsNothing);
    });

    testWidgets('nobody is told to start a course that they are in', (
      tester,
    ) async {
      contents
        ..troubleWith = 'course_status_info'
        ..trouble = 500;
      await openCourse(tester);
      await tester.tap(find.byType(GoBack));
      await tester.pumpAndSettle();
      await pressCard(tester);
      await letRequestsFinish(tester);
      await tester.pumpAndSettle();
      expect(find.text('Try Again'), findsOneWidget);
      expect(find.text('Start Course'), findsNothing);
    });

    testWidgets('the learner can go on before the results are here', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final holds = contents.holdsProgress = Completer();
      contents.unreleased = 6;
      await openLearn(tester);
      await pressCard(tester);
      await waitFor(tester, 'Resume Course');
      // The app would count something else than the website.
      expect(find.textContaining('You have completed'), findsNothing);
      expect(find.bySemanticsLabel(outline), findsOneWidget);

      holds.complete();
      await letRequestsFinish(tester);
      await tester.pumpAndSettle();
      expect(
        find.text('You have completed 10% of the course progress'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(outline), findsNothing);
      semantics.dispose();
    });
  });

  testWidgets('pulling down asks for the newest', (tester) async {
    await openCourse(tester);
    contents.lastUnit.parts.last.done = true;
    await tester.fling(find.text(currentCourse), const Offset(0, 400), 1000);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await letRequestsFinish(tester);
    await tester.pumpAndSettle();
    expect(
      find.text('You have completed 50% of the course progress'),
      findsOneWidget,
    );
  }, variant: bothPhones);
}
