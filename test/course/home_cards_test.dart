import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wb_academy/core/parts/buttons.dart';
import 'package:wb_academy/core/parts/notice_row.dart';

import '../both_phones.dart';
import '../fake_accounts.dart';
import '../fake_contents.dart';
import '../fake_lms.dart';
import '../open_app.dart';
import 'course_steps.dart';

void main() {
  late FakeContents contents;

  setUp(() async {
    useNewPhone();
    final accounts = FakeAccounts();
    (await FakeLms.start()).answer = accounts.answer;
    contents = accounts.contents;
  });

  group('the card about videos', () {
    testWidgets('says how many are watched, and which is next', (tester) async {
      await openCourse(tester);
      await nextCard(tester);
      expect(onScreen('Videos'), findsOneWidget);
      expect(onScreen('1/2 Completed'), findsOneWidget);
      expect(onScreen('Next Video'), findsOneWidget);
      await expectLeadsTo(tester, row('Reading aloud'), 'Reading aloud');
    });

    testWidgets('says when all are watched', (tester) async {
      contents.lastUnit.parts.last.done = true;
      await openCourse(tester);
      await nextCard(tester);
      expect(onScreen('2/2 Completed'), findsOneWidget);
      expect(onScreen('You’re all caught up on videos!'), findsOneWidget);
      expect(find.text('Next Video'), findsNothing);
    });

    testWidgets(
      'counts those that are still locked, but none of them is next',
      (tester) async {
        contents.sections = [
          FakeBlock.section('Week 1', [
            FakeBlock.subsection('Getting started', [
              FakeBlock.unit('Welcome', [
                FakeBlock.video('A greeting', done: true),
              ]),
            ]),
            FakeBlock.subsection('Later', isLocked: true, [
              FakeBlock.unit('More', [FakeBlock.video('Reading aloud')]),
            ]),
          ]),
        ];
        await openCourse(tester);
        // The first card doesn't lead there either.
        expect(find.byType(NoticeRow).hitTestable(), findsNothing);
        await nextCard(tester);
        expect(onScreen('1/2 Completed'), findsOneWidget);
        expect(find.byType(NoticeRow).hitTestable(), findsNothing);
        expect(find.textContaining('all caught up'), findsNothing);
      },
    );

    testWidgets('doesn’t lead into an exam with a time limit', (tester) async {
      contents.sections = [
        FakeBlock.section('Week 1', [
          FakeBlock.subsection('Exam', kind: 'Exam', isTimed: true, [
            FakeBlock.unit('Questions', [FakeBlock.video('Case study')]),
          ]),
          FakeBlock.subsection('Later', [
            FakeBlock.unit('More', [FakeBlock.video('Reading aloud')]),
          ]),
        ]),
      ];
      await openCourse(tester);
      await nextCard(tester);
      expect(onScreen('0/2 Completed'), findsOneWidget);
      expect(row('Reading aloud'), findsOneWidget);
    });

    testWidgets('says when there are none', (tester) async {
      contents.sections = [
        homework([(name: 'Homework 1', days: null, done: false)]),
      ];
      await openCourse(tester);
      await nextCard(tester);
      expect(onScreen('No videos available for this course.'), findsOneWidget);
      expect(find.text('All Videos'), findsNothing);
    });
  });

  group('the card about assignments', () {
    Future<void> openCard(WidgetTester tester) async {
      await openCourse(tester);
      await nextCard(tester);
      await nextCard(tester);
      expect(onScreen('Assignments'), findsOneWidget);
    }

    testWidgets('says how many are done, and which is due next', (
      tester,
    ) async {
      contents.sections = [
        homework([
          (name: 'Homework 1', days: 9, done: true),
          (name: 'Homework 2', days: null, done: false),
          (name: 'Homework 3', days: 8, done: false),
          (name: 'Homework 4', days: 1, done: false),
        ]),
      ];
      await openCard(tester);
      expect(onScreen('1 of 4 assignments completed'), findsOneWidget);
      expect(onScreen('Next Assignment'), findsOneWidget);
      expect(
        find.descendant(
          of: row('Homework 4'),
          matching: find.text('Due Tomorrow'),
        ),
        findsOneWidget,
      );
      await expectLeadsTo(tester, row('Homework 4'), 'Questions of Homework 4');
    });

    testWidgets('says that the next one is late', (tester) async {
      contents.sections = [
        homework([
          (name: 'Homework 1', days: 4, done: false),
          (name: 'Homework 2', days: -3, done: false),
        ]),
      ];
      await openCard(tester);
      expect(onScreen('Past due'), findsOneWidget);
      expect(row('Homework 2'), findsOneWidget);
      expect(find.text('Next Assignment'), findsNothing);
    });

    testWidgets('one is done once its problems are, as on the Learn tab', (
      tester,
    ) async {
      contents.sections = [
        FakeBlock.section('Week 1', [
          FakeBlock.subsection('Homework 1', kind: 'Homework', [
            FakeBlock.unit('Questions', [
              // The learner never read this.
              FakeBlock.text(),
              FakeBlock.problem(done: true),
            ]),
          ]),
        ]),
      ];
      await openCard(tester);
      expect(onScreen('1 of 1 assignments completed'), findsOneWidget);
      expect(onScreen('You’re all caught up on assignments!'), findsOneWidget);
    });

    for (final (why, exam) in [
      (
        'is locked',
        FakeBlock.subsection('Exam', kind: 'Exam', isLocked: true, [
          FakeBlock.unit('The exam', [FakeBlock.problem()]),
        ]),
      ),
      (
        'staff have hidden',
        FakeBlock.subsection('Exam', kind: 'Exam', isHidden: true, [
          FakeBlock.unit('The exam', [FakeBlock.problem()]),
        ]),
      ),
    ]) {
      testWidgets('counts one that $why, without saying that all are done', (
        tester,
      ) async {
        contents.sections = [
          homework([(name: 'Homework 1', days: null, done: true)]),
          FakeBlock.section('Week 2', [exam]),
        ];
        await openCard(tester);
        expect(onScreen('1 of 2 assignments completed'), findsOneWidget);
        expect(find.byType(NoticeRow).hitTestable(), findsNothing);
        expect(find.textContaining('all caught up'), findsNothing);
      });
    }

    testWidgets('knows of an exam with a time limit', (tester) async {
      contents.sections = [
        FakeBlock.section('Week 1', [
          FakeBlock.subsection('Exam', kind: 'Exam', isTimed: true, [
            FakeBlock.unit('The exam', [FakeBlock.problem()]),
          ]),
        ]),
      ];
      contents.last = null;
      await openCard(tester);
      expect(row('Exam'), findsOneWidget);
    });

    testWidgets('leaves out one with nothing in it yet', (tester) async {
      contents.sections = [
        FakeBlock.section('Week 1', [
          FakeBlock.subsection('Homework 1', const [], kind: 'Homework'),
          FakeBlock.subsection('Homework 2', kind: 'Homework', [
            FakeBlock.unit('To come', []),
          ]),
          FakeBlock.subsection('Homework 3', kind: 'Homework', [
            FakeBlock.unit('To come', []),
            FakeBlock.unit('Questions', [FakeBlock.problem()]),
          ]),
        ]),
      ];
      await openCard(tester);
      expect(onScreen('0 of 3 assignments completed'), findsOneWidget);
      await expectLeadsTo(tester, row('Homework 3'), 'Questions');
      expect(row('Homework 1'), findsNothing);
      expect(row('Homework 2'), findsNothing);
    });

    testWidgets('says when there are none', (tester) async {
      contents.sections = [
        FakeBlock.section('Week 1', [
          FakeBlock.subsection('Getting started', [contents.lastUnit]),
        ]),
      ];
      await openCard(tester);
      expect(
        onScreen('No assignments available for this course.'),
        findsOneWidget,
      );
      expect(find.text('All Assignments'), findsNothing);
    });
  });

  group('the card about grades', () {
    Future<void> openCard(WidgetTester tester) async {
      await openCourse(tester);
      for (var i = 0; i < 3; i++) {
        await nextCard(tester);
      }
      expect(onScreen('Grades'), findsOneWidget);
    }

    testWidgets('says what the grade is, and what is needed', (tester) async {
      contents
        ..grade = 0.57
        // Whoever has a D passes.
        ..cutoffs = {'A': 0.9, 'B': 0.8, 'D': 0.6};
      contents.sections.first.parts.last.parts.first.parts.last.done = true;
      await openCard(tester);
      expect(onScreen('Current Overall Weighted Grade: 57%'), findsOneWidget);
      expect(
        onScreen('A weighted grade of 60% is required to pass this course'),
        findsOneWidget,
      );
      for (final (kind, done) in [
        ('Homework', '1/1 Completed'),
        ('Exam', '0/1 Completed'),
      ]) {
        expect(onScreen(kind), findsOneWidget);
        expect(onScreen(done), findsOneWidget);
      }
    });

    testWidgets('counts what is handed in, even once staff have hidden it', (
      tester,
    ) async {
      contents.sections = [
        homework([(name: 'Homework 1', days: null, done: false)]),
        FakeBlock.section('Week 2', [
          FakeBlock.subsection('Homework 2', kind: 'Homework', isHidden: true, [
            FakeBlock.unit('Questions', [FakeBlock.problem(done: true)]),
          ]),
        ]),
      ];
      await openCard(tester);
      expect(
        tester.widget<Text>(onScreen('1/2 Completed')).semanticsLabel,
        '1 of 2 assignments completed',
      );
    });

    testWidgets('leaves out what is needed to pass if staff have not said', (
      tester,
    ) async {
      contents.cutoffs = {};
      await openCard(tester);
      expect(onScreen('Current Overall Weighted Grade: 0%'), findsOneWidget);
      expect(find.textContaining('is required to pass'), findsNothing);
    });

    testWidgets('does not deny assignments that open later', (tester) async {
      contents.sections = [
        FakeBlock.section('Week 1', [
          FakeBlock.subsection('Getting started', [contents.lastUnit]),
        ]),
        FakeBlock.section('Week 2', [
          FakeBlock.subsection(
            'Homework 1',
            kind: 'Homework',
            isReleased: false,
            [
              FakeBlock.unit('Questions', [FakeBlock.problem()]),
            ],
          ),
        ]),
      ];
      await openCard(tester);
      expect(onScreen('Current Overall Weighted Grade: 0%'), findsOneWidget);
      expect(find.textContaining('does not contain'), findsNothing);
      await tester.tap(iconAction('Previous Page'));
      await tester.pumpAndSettle();
      expect(onScreen('0 of 1 assignments completed'), findsOneWidget);
    });

    for (final (why, status) in [
      ('the course has no page about them', 404),
      ('the server has trouble', 500),
    ]) {
      testWidgets('says that there are none now if $why', (tester) async {
        contents
          ..troubleWith = 'progress'
          ..trouble = status;
        await openCard(tester);
        expect(onScreen('Grades are not currently available.'), findsOneWidget);
        expect(find.textContaining('Weighted Grade'), findsNothing);
      });
    }

    testWidgets('says when nothing is graded', (tester) async {
      contents.sections = [
        FakeBlock.section('Week 1', [
          FakeBlock.subsection('Getting started', [contents.lastUnit]),
        ]),
      ];
      await openCard(tester);
      expect(
        onScreen('This course does not contain graded assignments.'),
        findsOneWidget,
      );
      expect(find.textContaining('Weighted Grade'), findsNothing);
    });
  });

  group('the cards', () {
    /// The title of the card that shows.
    void expectShows(String title) {
      for (final each in [
        'Course Completion',
        'Videos',
        'Assignments',
        'Grades',
      ]) {
        expect(
          onScreen(each),
          each == title ? findsOneWidget : findsNothing,
          reason: each,
        );
      }
    }

    testWidgets('move with a swipe or the arrows', (tester) async {
      await openCourse(tester);
      expectShows('Course Completion');
      expect(
        tester.widget<IconAction>(iconAction('Previous Page')).onPressed,
        isNull,
      );

      await tester.fling(
        find.text('Course Completion'),
        const Offset(-200, 0),
        800,
      );
      await tester.pumpAndSettle();
      expectShows('Videos');
      await nextCard(tester);
      expectShows('Assignments');
      await nextCard(tester);
      expectShows('Grades');
      expect(
        tester.widget<IconAction>(iconAction('Next Page')).onPressed,
        isNull,
      );
      await tester.tap(iconAction('Previous Page'));
      await tester.pumpAndSettle();
      expectShows('Assignments');
    }, variant: bothPhones);

    testWidgets('stay where they are when the phone is turned', (tester) async {
      await openCourse(tester);
      await nextCard(tester);
      await nextCard(tester);
      Future<void> turn(double width) async {
        tester.view.physicalSize = Size(width, 1200) * 3;
        await tester.pumpAndSettle();
      }

      await turn(844);
      expectShows('Assignments');
      await turn(390);
      expectShows('Assignments');
      await nextCard(tester);
      await turn(844);
      await turn(390);
      expectShows('Grades');
    });
  });
}
