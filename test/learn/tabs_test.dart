import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wb_academy/core/parts/page_tabs.dart';

import '../auth/sign_in_steps.dart';
import '../both_phones.dart';
import '../fake_accounts.dart';
import '../fake_courses.dart' show currentCourse;
import '../fake_lms.dart';
import '../open_app.dart';
import '../wait_for.dart';

void main() {
  setUp(() async {
    useNewPhone();
    (await FakeLms.start()).answer = FakeAccounts().answer;
  });

  testWidgets('a learner starts at their courses, with Profile beside them', (
    tester,
  ) async {
    await openSignInScreen(tester);
    await signIn(tester);
    await waitUntil(tester, () => home.evaluate().isNotEmpty);
    await letRequestsFinish(tester);

    // The tab, and the title of its page.
    expect(find.text('Learn'), findsNWidgets(2));
    expect(find.text('Log out'), findsNothing);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text(tashi), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Theme'), findsOneWidget);
    expect(find.text('Log out'), findsOneWidget);
    expect(find.text('Learn'), findsOneWidget);

    await tester.tap(find.text('Learn'));
    await tester.pumpAndSettle();
    expect(find.text('Learn'), findsNWidgets(2));
  });

  testWidgets('tapping the tab again leads back to the top of its page', (
    tester,
  ) async {
    await openSignInScreen(tester);
    await signIn(tester);
    await waitUntil(tester, () => home.evaluate().isNotEmpty);
    await letRequestsFinish(tester);
    await tester.pumpAndSettle();
    final course = find.text(currentCourse);
    final place = tester.getTopLeft(course);
    await tester.drag(
      find.bySubtype<CustomScrollView>(),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(course).dy, lessThan(place.dy));

    await tester.tap(tabs.first);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(course), place);
  }, variant: bothPhones);

  testWidgets('and leaves the other pages where they were', (tester) async {
    tester.view.physicalSize = const Size(390, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await openSignInScreen(tester);
    await signIn(tester);
    await waitForHome(tester);
    await tester.tap(tabs.first);
    await tester.pumpAndSettle();
    await tester.drag(find.bySubtype<CustomScrollView>(), const Offset(0, -80));
    await tester.pumpAndSettle();
    final place = tester.getTopLeft(find.text(currentCourse));

    await tester.tap(tabs.last);
    await tester.pumpAndSettle();
    await tester.tap(tabs.last);
    await tester.pumpAndSettle();
    await tester.tap(tabs.first);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text(currentCourse)), place);
  }, variant: bothPhones);

  /// Signs in on a phone that is low enough for its pages to scroll.
  Future<void> openOnSmallPhone(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 600);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
    tester.view.viewPadding = const FakeViewPadding(top: 47, bottom: 34);
    addTearDown(tester.view.reset);
    await openSignInScreen(tester);
    await signIn(tester);
    await waitForHome(tester);
    await tester.tap(tabs.first);
    await tester.pumpAndSettle();
  }

  testWidgets('the bar floats, and the page beside it can be touched', (
    tester,
  ) async {
    await openOnSmallPhone(tester);
    final course = find.text(currentCourse);
    final before = tester.getTopLeft(course).dy;

    final beside = Offset(12, tester.getCenter(tabs.first).dy);
    await tester.dragFrom(beside, const Offset(0, -100));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(course).dy, lessThan(before));
  }, variant: bothPhones);

  testWidgets('the end of a page scrolls clear of the bar', (tester) async {
    await openOnSmallPhone(tester);
    await tester.tap(tabs.last);
    await tester.pumpAndSettle();
    await tester.fling(
      find.bySubtype<CustomScrollView>(),
      const Offset(0, -600),
      3000,
    );
    await tester.pumpAndSettle();
    expect(
      tester.getBottomLeft(find.text('Log out')).dy,
      lessThan(tester.getTopLeft(find.byType(PageTabs)).dy),
    );
  }, variant: bothPhones);

  testWidgets('a screen reader says which tab is open, and of how many', (
    tester,
  ) async {
    await openOnSmallPhone(tester);
    for (final (index, open) in [(0, true), (1, false)]) {
      expect(
        tester.getSemantics(tabs.at(index)),
        isSemantics(
          label: '${['Learn', 'Profile'][index]}\nTab ${index + 1} of 2',
          isSelected: open,
          hasTapAction: true,
        ),
      );
    }
  }, variant: bothPhones);
}
