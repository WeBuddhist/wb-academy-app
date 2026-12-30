import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wb_academy/core/parts/buttons.dart';
import 'package:wb_academy/core/parts/tab_row.dart';
import 'package:wb_academy/course/course_tab.dart';

import '../both_phones.dart';
import '../fake_accounts.dart';
import '../fake_courses.dart';
import '../fake_lms.dart';
import '../open_app.dart';
import 'course_steps.dart';

void main() {
  setUp(() async {
    useNewPhone();
    (await FakeLms.start()).answer = FakeAccounts().answer;
  });

  Finder tab(String name) => find.descendant(
    of: find.byType(TabRow<CourseTab>),
    matching: find.text(name),
  );

  testWidgets('a course has seven tabs, and most are still to come', (
    tester,
  ) async {
    await openCourse(tester);
    const others = [
      'Content',
      'Progress',
      'Dates',
      'Downloads',
      'Discussions',
      'More',
    ];
    // In this order.
    final places = [
      for (final name in ['Home', ...others]) tester.getCenter(tab(name)).dx,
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

      await tester.tap(tab('Content'));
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
}
