import 'package:flutter_test/flutter_test.dart';
import 'package:wb_academy/core/parts/app_icon.dart';
import 'package:wb_academy/core/parts/buttons.dart';

import '../both_phones.dart';
import '../fake_accounts.dart';
import '../fake_contents.dart';
import '../fake_lms.dart';
import '../open_app.dart';
import 'course_steps.dart';

/// Everything in a course, on its Content tab.
void main() {
  late FakeAccounts accounts;
  late FakeContents contents;

  setUp(() async {
    useNewPhone();
    accounts = FakeAccounts();
    contents = accounts.contents;
    (await FakeLms.start()).answer = accounts.answer;
  });

  /// A section with one subsection, called [subsection].
  FakeBlock week(String name, String subsection, {required bool done}) =>
      FakeBlock.section(name, [
        FakeBlock.subsection(subsection, [
          FakeBlock.unit('Text about $subsection', [
            FakeBlock.text(done: done),
          ]),
        ]),
      ]);

  testWidgets('shows every section with what is in it, in order', (
    tester,
  ) async {
    await openContent(tester);
    expectInOrder(tester, [
      'Week 1',
      'Getting started',
      'First homework',
      'Week 2',
      'Final exam',
    ]);
    expect(find.text('0/2 Sections Completed'), findsOneWidget);
  }, variant: bothPhones);

  testWidgets('leaves out a section that has nothing to see yet', (
    tester,
  ) async {
    contents.sections.add(FakeBlock.section('Week 3', []));
    await openContent(tester);
    expect(find.text('Week 2'), findsOneWidget);
    expect(find.text('Week 3'), findsNothing);
    expect(find.text('0/2 Sections Completed'), findsOneWidget);
  });

  testWidgets('a section closes and opens again', (tester) async {
    await openContent(tester);
    await choose(tester, 'Week 1');
    expect(find.text('Getting started'), findsNothing);
    expect(find.text('Final exam'), findsOneWidget);
    await choose(tester, 'Week 1');
    expect(find.text('Getting started'), findsOneWidget);
  }, variant: bothPhones);

  group('a completed section', () {
    setUp(() {
      contents.sections = [
        week('Week 1', 'Refuge', done: true),
        week('Week 2', 'Bodhicitta', done: false),
      ];
      contents.last = contents.sections.first.of('html').first;
    });

    testWidgets('begins closed, and has a mark', (tester) async {
      await openContent(tester);
      expect(find.text('1/2 Sections Completed'), findsOneWidget);
      expect(find.text('Refuge'), findsNothing);
      expect(find.text('Bodhicitta'), findsOneWidget);
      expect(doneMark('Week 1'), findsOneWidget);
      await choose(tester, 'Week 1');
      expect(doneMark('Refuge'), findsOneWidget);
      expect(doneMark('Bodhicitta'), findsNothing);
    }, variant: bothPhones);

    testWidgets('can be hidden', (tester) async {
      await openContent(tester);
      await choose(tester, 'Hide Completed');
      expect(find.text('Week 1'), findsNothing);
      expect(find.text('Week 2'), findsOneWidget);
      // How far the learner is stays the same.
      expect(find.text('1/2 Sections Completed'), findsOneWidget);
      await choose(tester, 'View Completed');
      expect(find.text('Week 1'), findsOneWidget);
    }, variant: bothPhones);
  });

  testWidgets('an empty subsection does not keep a section from completion', (
    tester,
  ) async {
    contents.sections = [week('Week 1', 'Refuge', done: true)];
    contents.sections.first.parts.add(FakeBlock.subsection('To come', []));
    contents.last = contents.sections.first.of('html').first;
    await openContent(tester);
    expect(find.text('1/1 Sections Completed'), findsOneWidget);
    await choose(tester, 'Week 1');
    expect(doneMark('Refuge'), findsOneWidget);
    expect(find.text('To come'), findsOneWidget);
    expect(doneMark('To come'), findsNothing);
  });

  testWidgets('a section with only an empty subsection still shows', (
    tester,
  ) async {
    contents.sections.add(
      FakeBlock.section('Week 3', [FakeBlock.subsection('To come', [])]),
    );
    await openContent(tester);
    expect(find.text('Week 3'), findsOneWidget);
    expect(find.text('To come'), findsOneWidget);
    // Nothing in it can be completed yet.
    expect(find.text('0/2 Sections Completed'), findsOneWidget);
  });

  testWidgets('nothing can be hidden while no section is completed', (
    tester,
  ) async {
    await openContent(tester);
    expect(find.text('Hide Completed'), findsNothing);
    expect(find.text('View Completed'), findsNothing);
  });

  testWidgets('nothing is completed before the learner has begun', (
    tester,
  ) async {
    contents
      ..sections = [
        FakeBlock.section('Week 1', [
          FakeBlock.subsection('Meet the others', [
            FakeBlock.unit('Say hello', [FakeBlock.discussion()]),
          ]),
        ]),
      ]
      ..last = null;
    await openContent(tester);
    expect(find.text('0/1 Sections Completed'), findsOneWidget);
    expect(find.text('Meet the others'), findsOneWidget);
    expect(findAppIcon(AppIcon.done), findsNothing);
  });

  testWidgets('says of an assignment what it is and when it is due', (
    tester,
  ) async {
    contents.sections = [
      homework([
        (name: 'Open', days: null, done: false),
        (name: 'Soon', days: 1, done: false),
        (name: 'Late', days: -3, done: false),
        (name: 'Handed in', days: -3, done: true),
      ]),
    ];
    await openContent(tester);
    expect(listed('Homework'), findsNWidgets(4));
    expect(listed('Homework · Due Tomorrow'), findsOneWidget);
    expect(listed('Homework · Past due'), findsOneWidget);
  }, variant: bothPhones);

  testWidgets('says when a reading is due that gives no points', (
    tester,
  ) async {
    contents.sections = [
      FakeBlock.section('Week 1', [
        FakeBlock.subsection('Reading', due: inDays(1), [
          FakeBlock.unit('A text', [FakeBlock.text()]),
        ]),
      ]),
    ];
    contents.last = null;
    await openContent(tester);
    expect(listed('Due Tomorrow'), findsOneWidget);
  });

  testWidgets('nothing is late in a course that has ended', (tester) async {
    (accounts.courses.current!['course']! as Map)['end'] =
        '2026-12-05T00:00:00Z';
    contents.sections = [
      homework([(name: 'Late', days: -40, done: false)]),
    ];
    await openContent(tester);
    expect(listed('Homework'), findsOneWidget);
    expect(find.textContaining('due', findRichText: true), findsNothing);
  });

  testWidgets('leads on to where the learner was', (tester) async {
    await openContent(tester);
    await expectLeadsTo(tester, find.byType(MainButton), 'How to read');
  });

  testWidgets('shows what is to come while there are no units yet', (
    tester,
  ) async {
    contents
      ..sections = [
        FakeBlock.section('Week 1', [FakeBlock.subsection('To come', [])]),
      ]
      ..last = null;
    await openContent(tester);
    expect(find.text('Week 1'), findsOneWidget);
    expect(find.text('To come'), findsOneWidget);
    // Nowhere to go on, and nothing to count.
    expect(find.byType(MainButton), findsNothing);
    expect(find.textContaining('Completed'), findsNothing);
    await tester.tap(find.text('To come'));
    await tester.pumpAndSettle();
    expect(
      find.text('No course content is currently available.'),
      findsOneWidget,
    );
  }, variant: bothPhones);

  testWidgets('says so when the course is empty', (tester) async {
    contents
      ..sections = []
      ..last = null;
    await openContent(tester);
    expect(
      find.text('No course content is currently available.'),
      findsOneWidget,
    );
  });

  testWidgets('stays as it was while the learner looks at another tab', (
    tester,
  ) async {
    await openContent(tester);
    await choose(tester, 'Week 1');
    await choose(tester, 'Home');
    await choose(tester, 'Content');
    expect(find.text('Getting started'), findsNothing);
    expect(find.text('Final exam'), findsOneWidget);
  });
}
