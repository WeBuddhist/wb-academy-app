import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wb_academy/core/parts/app_icon.dart';
import 'package:wb_academy/core/parts/buttons.dart';
import 'package:wb_academy/core/parts/cupertino_rows.dart';
import 'package:wb_academy/core/parts/notice_row.dart';
import 'package:wb_academy/lesson/lesson_screen.dart';
import 'package:wb_academy/lesson/video_screen.dart';

import '../auth/sign_in_steps.dart';
import '../both_phones.dart';
import '../fake_contents.dart';
import '../fake_courses.dart';
import '../open_app.dart';
import '../wait_for.dart';

/// Signs in, and stops at the Learn tab.
Future<void> openLearn(WidgetTester tester) async {
  useTallScreen(tester);
  await openSignInScreen(tester);
  await signIn(tester);
  await waitForLearn(tester);
}

/// Presses the card of the current course on the Learn tab, and waits until its
/// page is there. The server may hold back what is on it.
Future<void> pressCard(WidgetTester tester) async {
  await tester.tap(find.text(currentCourse));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

/// Signs in, and opens the current course.
Future<void> openCourse(WidgetTester tester) async {
  await openLearn(tester);
  await pressCard(tester);
  await letRequestsFinish(tester);
  await tester.pumpAndSettle();
}

/// Signs in, and opens the Content tab of the current course at [list], such as
/// "Videos".
Future<void> openContent(WidgetTester tester, [String? list]) async {
  await openCourse(tester);
  await tester.tap(find.text('Content'));
  await tester.pumpAndSettle();
  if (list != null) await choose(tester, list);
}

/// Presses [name], and waits until everything has moved.
Future<void> choose(WidgetTester tester, String name) async {
  await tester.tap(find.text(name).hitTestable());
  await tester.pumpAndSettle();
}

/// The row in a list that has all of [words] on it.
Finder listed(String words) => find
    .ancestor(
      of: find.textContaining(words, findRichText: true),
      matching: find.byWidgetPredicate(
        (it) => it is ListTile || it is CupertinoRow,
      ),
    )
    .hitTestable();

/// The mark that says that what the row with [name] leads to is completed.
Finder doneMark(String name) =>
    find.descendant(of: listed(name), matching: findAppIcon(AppIcon.done));

/// Expects these [names] below each other, in this order.
void expectInOrder(WidgetTester tester, List<String> names) {
  final places = [
    for (final name in names) tester.getTopLeft(find.text(name)).dy,
  ];
  expect(places, orderedEquals([...places]..sort()), reason: '$names');
}

/// Shows the next card, with the arrow below.
Future<void> nextCard(WidgetTester tester) async {
  await tester.ensureVisible(iconAction('Next Page'));
  await tester.pumpAndSettle();
  await tester.tap(iconAction('Next Page'));
  await tester.pumpAndSettle();
}

/// [text] on the card that shows.
Finder onScreen(String text) => find.text(text).hitTestable();

/// The row with [title] on the card that shows.
Finder row(String title) => find.widgetWithText(NoticeRow, title).hitTestable();

/// Whether [button] leads to the page called [title], of a unit or a video. Goes
/// back afterwards.
Future<void> expectLeadsTo(
  WidgetTester tester,
  Finder button,
  String title,
) async {
  await tapAndWait(tester, button);
  expect(
    find.descendant(
      of: find.byWidgetPredicate(
        (it) => it is LessonScreen || it is VideoScreen,
      ),
      matching: find.text(title),
    ),
    findsOneWidget,
  );
  // The course asks the server again then.
  await tapAndWait(tester, find.byType(GoBack));
}

/// The last minute of the day in so many [days], as the server gives it.
String inDays(int days) {
  final now = DateTime.now();
  return DateTime(
    now.year,
    now.month,
    now.day + days,
    23,
    59,
  ).toUtc().toIso8601String();
}

/// Makes a section with one subsection for each of [assignments], each with one
/// problem.
FakeBlock homework(List<({String name, int? days, bool done})> assignments) =>
    FakeBlock.section('Week 1', [
      for (final (:name, :days, :done) in assignments)
        FakeBlock.subsection(
          name,
          kind: 'Homework',
          due: days == null ? null : inDays(days),
          [
            FakeBlock.unit('Questions of $name', [
              FakeBlock.problem(done: done),
            ]),
          ],
        ),
    ]);
