import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wb_academy/core/parts/wait.dart';
import 'package:wb_academy/core/problem_card.dart';
import 'package:wb_academy/lesson/lesson_view.dart';
import 'package:wb_academy/lesson/lesson_screen.dart';

import '../course/course_steps.dart';
import '../fake_accounts.dart';
import '../fake_contents.dart';
import '../fake_player.dart';
import '../fake_web_view.dart';
import '../wait_for.dart';

/// The page of [block] on the server.
String pageOf(FakeAccounts accounts, FakeBlock block) =>
    'https://staging.sherab.org/xblock/${accounts.contents.idOf(block)}';

/// The pages that the app opened, without how it ended each.
List<String> get openedPages => [
  for (final address in FakeWebView.current.opened)
    if (address != 'about:blank') address,
];

/// Whether the page of a lesson is on the screen, and nothing on top of it.
bool get showsPage {
  bool has(Type part) => find
      .descendant(of: find.byType(LessonView), matching: find.byType(part))
      .evaluate()
      .isNotEmpty;
  return find.byType(LessonView).evaluate().isNotEmpty &&
      !has(Outline) &&
      !has(ProblemCard);
}

/// Presses [button], which leads to another lesson or away from this one.
Future<void> press(WidgetTester tester, String button) =>
    tapAndWait(tester, find.text(button).hitTestable());

/// The learner reads that something didn't work. An iPhone says it in a window.
Future<void> closeMessage(WidgetTester tester) async {
  if (defaultTargetPlatform == TargetPlatform.iOS) await press(tester, 'OK');
}

/// The learner completes [block], such as by reading it to its end.
Future<void> completeLesson(
  WidgetTester tester,
  FakeAccounts accounts,
  FakeBlock block,
) async {
  accounts.contents.complete(block);
  FakeWebView.current.complete(accounts.contents.idOf(block));
  await tester.pumpAndSettle();
}

/// [text] on the page of a lesson.
Finder onLesson(String text) =>
    find.descendant(of: find.byType(LessonScreen), matching: find.text(text));

/// The mark at the top that says that the lesson is completed.
Finder get completedMark => find.descendant(
  of: find.byType(LessonScreen),
  matching: find.bySemanticsLabel('Completed'),
);

/// Makes the course begin with [talk], and end with a text after it.
void beginWith(FakeContents contents, FakeBlock talk) => contents
  ..sections = [
    FakeBlock.section('Week 1', [
      FakeBlock.subsection('Getting started', [
        FakeBlock.unit('Listening', [talk]),
        FakeBlock.unit('How to read', [FakeBlock.text()]),
      ]),
    ]),
  ]
  ..last = null;

/// Opens the video that the course begins with. A file is of that [size]. With a
/// screen reader it never [settles], because it says where the video is.
Future<void> openTalk(
  WidgetTester tester, {
  Size? size,
  bool settles = true,
}) async {
  await openCourse(tester);
  await tester.tap(find.text('Start Course'));
  await letRequestsFinish(tester);
  // Until then a sign turns.
  FakeWebView.current.video?.arrive();
  FakePlayer.current.file?.arrive(size: size ?? const Size(1920, 1080));
  settles
      ? await tester.pumpAndSettle()
      : await tester.pump(const Duration(seconds: 1));
}

/// What the app asks of the phone's screen from now on: the directions that it
/// may turn to, or none to leave that to the learner.
List<Object?> keepTurns(WidgetTester tester) {
  final turns = <Object?>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'SystemChrome.setPreferredOrientations') {
      turns.add(call.arguments);
    }
    return null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
  return turns;
}
