import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import '../both_phones.dart';
import '../fake_accounts.dart';
import '../fake_contents.dart';
import '../fake_lms.dart';
import '../open_app.dart';
import '../wait_for.dart';
import 'course_steps.dart';

/// The lists of videos and of assignments on the Content tab of a course.
void main() {
  late FakeAccounts accounts;
  late FakeContents contents;

  setUp(() async {
    useNewPhone();
    accounts = FakeAccounts();
    contents = accounts.contents;
    (await FakeLms.start()).answer = accounts.answer;
  });

  group('videos', () {
    /// A section with one subsection that has these videos.
    FakeBlock week(String name, Map<String, bool> videos) =>
        FakeBlock.section(name, [
          FakeBlock.subsection('Talks of $name', [
            for (final MapEntry(key: video, value: done) in videos.entries)
              FakeBlock.unit('Page of $video', [
                FakeBlock.video(video, done: done),
              ]),
          ]),
        ]);

    testWidgets('are listed by section, with the subsection they are in', (
      tester,
    ) async {
      contents.sections = [
        week('Week 1', {'Refuge': true, 'Bodhicitta': false}),
        week('Week 2', {'Patience': false}),
      ];
      await openContent(tester, 'Videos');
      expect(find.text('1/3 Completed'), findsOneWidget);
      expectInOrder(tester, [
        'Week 1',
        'Refuge',
        'Bodhicitta',
        'Week 2',
        'Patience',
      ]);
      expect(find.text('1/2 Watched'), findsOneWidget);
      expect(find.text('0/1 Watched'), findsOneWidget);
      expect(listed('Talks of Week 1'), findsNWidgets(2));
      expect(doneMark('Refuge'), findsOneWidget);
      expect(doneMark('Bodhicitta'), findsNothing);
      await expectLeadsTo(tester, find.text('Patience'), 'Page of Patience');
    }, variant: bothPhones);

    testWidgets('leave out sections without any', (tester) async {
      await openContent(tester, 'Videos');
      expect(find.text('Week 1'), findsOneWidget);
      expect(find.text('Week 2'), findsNothing);
    });

    testWidgets('of a section that is watched are hidden at first', (
      tester,
    ) async {
      contents.sections = [
        week('Week 1', {'Refuge': true}),
        week('Week 2', {'Patience': false}),
      ];
      await openContent(tester, 'Videos');
      expect(find.text('Week 1'), findsNothing);
      expect(find.text('Patience'), findsOneWidget);
      await choose(tester, 'View Completed');
      expectInOrder(tester, ['Week 1', 'Refuge', 'Week 2', 'Patience']);
      await choose(tester, 'Hide Completed');
      expect(find.text('Week 1'), findsNothing);
    }, variant: bothPhones);

    testWidgets('that are all watched are not a blank page', (tester) async {
      contents.sections = [
        week('Week 1', {'Refuge': true}),
      ];
      await openContent(tester, 'Videos');
      expect(find.text('You’re all caught up on videos!'), findsOneWidget);
      await choose(tester, 'View Completed');
      expect(find.text('Refuge'), findsOneWidget);
    });

    testWidgets('can be missing from a course', (tester) async {
      contents
        ..sections = [
          FakeBlock.section('Week 1', [
            FakeBlock.subsection('Reading', [
              FakeBlock.unit('A page', [FakeBlock.text()]),
            ]),
          ]),
        ]
        ..last = null;
      await openContent(tester, 'Videos');
      expect(find.text('No videos available for this course.'), findsOneWidget);
    });
  });

  group('assignments', () {
    testWidgets('are listed by kind, with what each kind counts', (
      tester,
    ) async {
      await openContent(tester, 'Assignments');
      expect(find.text('0 of 2 assignments completed'), findsOneWidget);
      expectInOrder(tester, [
        'Homework',
        'First homework',
        'Exam',
        'Final exam',
      ]);
      // The same numbers as on the card about grades.
      expect(find.text('0/1 Completed · 40% of Grade'), findsOneWidget);
      expect(find.text('0/1 Completed · 60% of Grade'), findsOneWidget);
      expect(find.text('Getting started'), findsNothing);
      // Where in the course each is.
      expect(listed('Week 1'), findsOneWidget);
      expect(listed('Week 2'), findsOneWidget);
    }, variant: bothPhones);

    testWidgets('say which are done, due and late', (tester) async {
      contents.sections = [
        homework([
          (name: 'Handed in', days: -5, done: true),
          (name: 'Late', days: -3, done: false),
          (name: 'Soon', days: 0, done: false),
        ]),
      ];
      await openContent(tester, 'Assignments');
      expect(find.text('1 of 3 assignments completed'), findsOneWidget);
      expect(doneMark('Handed in'), findsOneWidget);
      expect(doneMark('Late'), findsNothing);
      expect(listed('Week 1 · Past due'), findsOneWidget);
      expect(listed('Week 1 · Due Today'), findsOneWidget);
      await tester.tap(find.text('Soon'));
      await tester.pumpAndSettle();
      expect(find.text('Questions of Soon'), findsOneWidget);
    }, variant: bothPhones);

    testWidgets('of a kind that is done are hidden at first', (tester) async {
      contents.sections = [
        homework([(name: 'Handed in', days: null, done: true)]),
        FakeBlock.section('Week 2', [
          FakeBlock.subsection('Final exam', kind: 'Exam', [
            FakeBlock.unit('The exam', [FakeBlock.problem()]),
          ]),
        ]),
      ];
      await openContent(tester, 'Assignments');
      expect(find.text('Handed in'), findsNothing);
      expect(find.text('Final exam'), findsOneWidget);
      await choose(tester, 'View Completed');
      expect(find.text('Handed in'), findsOneWidget);
    });

    testWidgets('that are not open yet are not a blank page', (tester) async {
      contents.sections = [
        homework([
          (name: 'Handed in', days: null, done: true),
          (name: 'To come', days: 20, done: false),
        ]),
      ];
      contents.sections.first.parts.last.isReleased = false;
      await openContent(tester, 'Assignments');
      expect(find.text('1 of 2 assignments completed'), findsOneWidget);
      expect(
        find.text('No other assignments are open right now.'),
        findsOneWidget,
      );
      await choose(tester, 'View Completed');
      expect(find.text('Handed in'), findsOneWidget);
      expect(find.text('To come'), findsNothing);
    }, variant: bothPhones);

    for (final (what, units) in [
      ('nothing', <FakeBlock>[]),
      ('an empty unit', [FakeBlock.unit('To come', [])]),
    ]) {
      testWidgets('with $what in them are neither done nor late', (
        tester,
      ) async {
        contents
          ..sections = [
            FakeBlock.section('Week 1', [
              FakeBlock.subsection(
                'Essay',
                kind: 'Homework',
                due: inDays(-3),
                units,
              ),
            ]),
          ]
          ..last = null;
        await openContent(tester, 'Assignments');
        expect(find.text('0 of 1 assignments completed'), findsOneWidget);
        expect(find.text('0/1 Completed · 40% of Grade'), findsOneWidget);
        expect(listed('Essay'), findsOneWidget);
        expect(doneMark('Essay'), findsNothing);
        expect(
          find.textContaining('Past due', findRichText: true),
          findsNothing,
        );
      });
    }

    testWidgets('that staff hid still keep their kind from being done', (
      tester,
    ) async {
      contents.sections = [
        homework([
          (name: 'Handed in', days: -5, done: true),
          (name: 'Missed', days: -3, done: false),
        ]),
      ];
      contents.sections.first.parts.last.isHidden = true;
      await openContent(tester, 'Assignments');
      expect(find.text('1/2 Completed · 40% of Grade'), findsOneWidget);
      expect(doneMark('Handed in'), findsOneWidget);
      expect(find.text('Missed'), findsNothing);
      expect(find.text('View Completed'), findsNothing);
    });

    testWidgets('count even if their grade stays secret', (tester) async {
      contents.sections = [
        homework([
          (name: 'Handed in', days: null, done: true),
          (name: 'Survey', days: null, done: false),
        ]),
      ];
      contents.sections.first.parts.last.isGradeSecret = true;
      await openContent(tester, 'Assignments');
      expect(find.text('1/2 Completed · 40% of Grade'), findsOneWidget);
      expect(listed('Survey'), findsOneWidget);
    });

    testWidgets('have the order of the grades, not of the course', (
      tester,
    ) async {
      contents.sections = contents.sections.reversed.toList();
      await openContent(tester, 'Assignments');
      expectInOrder(tester, ['Homework', 'Exam']);
    });

    testWidgets('wait for the grades, and then stay where they are', (
      tester,
    ) async {
      const outline = 'Please wait';
      final semantics = tester.ensureSemantics();
      final holds = contents.holdsProgress = Completer();
      await openLearn(tester);
      await pressCard(tester);
      await waitFor(tester, 'Resume Course');
      await tester.tap(find.text('Content'));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('Assignments'));
      await tester.pump(const Duration(seconds: 1));
      expect(find.bySemanticsLabel(outline), findsOneWidget);
      expect(find.text('First homework'), findsNothing);

      holds.complete();
      await letRequestsFinish(tester);
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(outline), findsNothing);
      expectInOrder(tester, ['Homework', 'Exam']);
      semantics.dispose();
    });

    for (final (why, status) in [
      ('the course has no page about them', 404),
      ('the server has trouble', 500),
    ]) {
      testWidgets('show without the grades if $why', (tester) async {
        contents
          ..troubleWith = 'progress'
          ..trouble = status;
        await openContent(tester, 'Assignments');
        expect(find.text('First homework'), findsOneWidget);
        expect(find.text('0/1 Completed'), findsNWidgets(2));
        expect(find.textContaining('of Grade'), findsNothing);
      });
    }

    testWidgets('can be missing from a course', (tester) async {
      contents.sections = contents.sections.take(1).toList();
      contents.sections.first.parts.removeLast();
      await openContent(tester, 'Assignments');
      expect(
        find.text('No assignments available for this course.'),
        findsOneWidget,
      );
    });
  });

  testWidgets('each link on a card of course home leads to its list', (
    tester,
  ) async {
    await openCourse(tester);
    for (final (link, seen) in [
      ('All Content', '0/2 Sections Completed'),
      ('All Videos', '1/2 Completed'),
      ('All Assignments', '0 of 2 assignments completed'),
    ]) {
      await choose(tester, link);
      expect(find.text(seen).hitTestable(), findsOneWidget, reason: link);
      await choose(tester, 'Home');
      // The same card as before.
      expect(find.text(link).hitTestable(), findsOneWidget);
      await nextCard(tester);
    }
  }, variant: bothPhones);
}
