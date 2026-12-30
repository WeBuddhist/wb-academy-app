import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wb_academy/core/parts/buttons.dart';
import 'package:wb_academy/core/parts/tab_row.dart';
import 'package:wb_academy/course/course_tab.dart';

import '../both_phones.dart';
import '../fake_accounts.dart';
import '../fake_contents.dart';
import '../fake_courses.dart';
import '../fake_lms.dart';
import '../open_app.dart';
import 'course_steps.dart';

void main() {
  late FakeContents contents;

  setUp(() async {
    useNewPhone();
    final accounts = FakeAccounts();
    contents = accounts.contents;
    (await FakeLms.start()).answer = accounts.answer;
  });

  Finder tab(String name) => find.descendant(
    of: find.byType(TabRow<CourseTab>),
    matching: find.text(name),
  );

  testWidgets('a course has seven tabs, and most are still to come', (
    tester,
  ) async {
    await openCourse(tester);
    const others = ['Progress', 'Dates', 'Downloads', 'Discussions', 'More'];
    // In this order.
    final places = [
      for (final name in ['Home', 'Content', ...others])
        tester.getCenter(tab(name)).dx,
    ];
    expect(places, orderedEquals([...places]..sort()));

    for (final name in others) {
      await tester.ensureVisible(tab(name));
      await tester.pumpAndSettle();
      await tester.tap(tab(name));
      await tester.pumpAndSettle();
      expect(find.text('Not built yet'), findsOneWidget);
      expect(find.byType(MainButton), findsNothing);
    }
    await tester.ensureVisible(tab('Home'));
    await tester.pumpAndSettle();
    await tester.tap(tab('Home'));
    await tester.pumpAndSettle();
    expect(find.byType(MainButton), findsOneWidget);
  }, variant: bothPhones);

  testWidgets('a tab that the edge cuts off moves into view when it opens', (
    tester,
  ) async {
    await openCourse(tester);
    final last = tab('Discussions');
    expect(tester.getRect(last).right, greaterThan(390));
    await tester.scrollUntilVisible(
      last,
      20,
      scrollable: find
          .ancestor(of: last, matching: find.byType(Scrollable))
          .first,
    );
    // As soon as a bit of it shows.
    await tester.tapAt(tester.getRect(last).centerLeft + const Offset(2, 0));
    await tester.pumpAndSettle();
    expect(find.text('Not built yet'), findsOneWidget);
    expect(tester.getRect(last).right, lessThan(390));
  }, variant: bothPhones);

  testWidgets('a screen reader says which tab is open', (tester) async {
    final semantics = tester.ensureSemantics();
    await openCourse(tester);
    void expectTab(String name, int place, {required bool open}) => expect(
      tester.getSemantics(tab(name)),
      isSemantics(
        label: '$name\nTab $place of 7',
        role: SemanticsRole.tab,
        // Or it says both.
        isButton: false,
        isSelected: open,
        hasTapAction: true,
      ),
    );
    expectTab('Home', 1, open: true);
    expectTab('Content', 2, open: false);
    await tester.tap(tab('Content'));
    await tester.pumpAndSettle();
    expectTab('Home', 1, open: false);
    expectTab('Content', 2, open: true);
    semantics.dispose();
  }, variant: bothPhones);

  testWidgets(
    'the tabs stay below the bar, which gets the name of the course',
    (tester) async {
      await openCourse(tester);
      tester.view.physicalSize = const Size(390, 500) * 3;
      await tester.pumpAndSettle();
      final names = find.text(currentCourse).hitTestable();
      expect(names, findsOneWidget);
      final inPage = tester.getTopLeft(names).dy;
      expect(tester.getTopLeft(find.byType(GoBack)).dy, lessThan(inPage));

      await tester.drag(names, const Offset(0, -480));
      await tester.pumpAndSettle();
      final row = tester.getRect(find.byType(TabRow<CourseTab>));
      expect(row.top, tester.getRect(find.byType(GoBack)).bottom);
      expect(names, findsOneWidget);
      expect(tester.getRect(names).bottom, lessThan(row.top));

      await tester.drag(find.byType(TabRow<CourseTab>), const Offset(-150, 0));
      await tester.pumpAndSettle();
      await tester.tap(tab('Progress'));
      await tester.pumpAndSettle();
      expect(find.text('Not built yet').hitTestable(), findsOneWidget);
      // This tab is so short that the page moves down again.
      expect(names, findsOneWidget);
      expect(
        tester.getTopLeft(names).dy,
        greaterThan(tester.getRect(find.byType(GoBack)).bottom),
      );
    },
    variant: bothPhones,
  );

  testWidgets('a tab begins at its top, however far down the last one was', (
    tester,
  ) async {
    contents.sections = [
      for (var i = 1; i < 20; i++)
        FakeBlock.section('Week $i', [
          FakeBlock.subsection('Talk $i', [
            FakeBlock.unit('Text $i', [FakeBlock.video('Video $i')]),
          ]),
        ]),
    ];
    contents.last = null;
    await openContent(tester);
    tester.view.physicalSize = const Size(390, 500) * 3;
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await tester.dragFrom(const Offset(195, 400), const Offset(0, -300));
      await tester.pumpAndSettle();
    }
    expect(find.text('Week 1').hitTestable(), findsNothing);
    final tabs = find.byType(TabRow<CourseTab>);
    final place = tester.getRect(tabs);
    await choose(tester, 'Home');
    // The tabs don't move, and the page begins right below them.
    expect(tester.getRect(tabs), place);
    expect(
      tester.getTopLeft(find.byType(MainButton)).dy,
      inInclusiveRange(place.bottom, place.bottom + 40),
    );
  }, variant: bothPhones);
}
