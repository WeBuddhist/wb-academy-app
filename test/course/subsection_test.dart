import 'package:flutter_test/flutter_test.dart';
import 'package:wb_academy/core/parts/app_icon.dart';
import 'package:wb_academy/core/parts/buttons.dart';

import '../both_phones.dart';
import '../fake_accounts.dart';
import '../fake_contents.dart';
import '../fake_lms.dart';
import '../open_app.dart';
import '../wait_for.dart';
import 'course_steps.dart';

/// The page of a subsection, and those that are locked.
void main() {
  late FakeAccounts accounts;
  late FakeContents contents;

  setUp(() async {
    useNewPhone();
    accounts = FakeAccounts();
    contents = accounts.contents;
    (await FakeLms.start()).answer = accounts.answer;
  });

  testWidgets('has its units, and says which are completed', (tester) async {
    await openContent(tester);
    await choose(tester, 'Getting started');
    expect(find.text('Week 1').hitTestable(), findsOneWidget);
    expectInOrder(tester, ['Getting started', 'Welcome', 'How to read']);
    expect(doneMark('Welcome'), findsOneWidget);
    expect(
      find.descendant(
        of: listed('How to read'),
        matching: findAppIcon(AppIcon.video),
      ),
      findsOneWidget,
    );
    await expectLeadsTo(tester, find.text('How to read'), 'How to read');
  }, variant: bothPhones);

  testWidgets('shows the newest when the learner pulls it down', (
    tester,
  ) async {
    await openContent(tester);
    await choose(tester, 'Getting started');
    contents.sections.first.parts.first.parts.add(
      FakeBlock.unit('A new page', [FakeBlock.text()]),
    );
    await tester.drag(find.text('Welcome'), const Offset(0, 400));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await letRequestsFinish(tester);
    await tester.pumpAndSettle();
    expect(find.text('A new page'), findsOneWidget);
  }, variant: bothPhones);

  testWidgets('says so when it is empty', (tester) async {
    contents.sections.first.parts.add(FakeBlock.subsection('To come', []));
    await openContent(tester);
    await choose(tester, 'To come');
    expect(
      find.text('No course content is currently available.'),
      findsOneWidget,
    );
  });

  group('a locked one', () {
    late FakeBlock first;

    setUp(() {
      first = FakeBlock.subsection('Taking refuge', [
        FakeBlock.unit('The three jewels', [FakeBlock.problem()]),
      ]);
      contents.sections = [
        FakeBlock.section('Week 1', [
          first,
          FakeBlock.subsection(
            'Going further',
            kind: 'Homework',
            isLocked: true,
            lockedBy: first,
            [
              FakeBlock.unit('Behind the lock', [
                FakeBlock.video('Secret'),
                FakeBlock.problem(),
              ]),
            ],
          ),
        ]),
      ];
      contents.last = null;
    });

    const why = 'You must complete “Taking refuge” to access this content.';

    testWidgets('says what to complete first, and leads there', (tester) async {
      await openContent(tester);
      final row = listed('Going further');
      expect(
        find.descendant(of: row, matching: findAppIcon(AppIcon.locked)),
        findsOneWidget,
      );
      expect(listed('Homework · Locked'), findsOneWidget);
      await choose(tester, 'Going further');
      expect(find.text(why), findsOneWidget);
      expect(find.text('Behind the lock'), findsNothing);
      await choose(tester, 'Go To Prerequisite');
      expect(find.text('The three jewels'), findsOneWidget);
    }, variant: bothPhones);

    testWidgets('says so for its videos and as an assignment too', (
      tester,
    ) async {
      await openContent(tester, 'Videos');
      expect(listed('Going further · Locked'), findsOneWidget);
      await choose(tester, 'Secret');
      expect(find.text(why), findsOneWidget);
      await tester.tap(find.byType(GoBack));
      await tester.pumpAndSettle();
      await choose(tester, 'Assignments');
      expect(listed('Week 1 · Locked'), findsOneWidget);
      await choose(tester, 'Going further');
      expect(find.text(why), findsOneWidget);
    });

    testWidgets('has no button if the learner cannot see what is first', (
      tester,
    ) async {
      first.isHidden = true;
      await openContent(tester);
      await choose(tester, 'Going further');
      expect(find.text(why), findsOneWidget);
      expect(find.text('Go To Prerequisite'), findsNothing);
    });
  });
}
