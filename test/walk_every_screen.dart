import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wb_academy/core/parts/app_icon.dart';
import 'package:wb_academy/core/parts/boxes.dart';
import 'package:wb_academy/core/parts/buttons.dart';
import 'package:wb_academy/core/parts/cupertino_rows.dart';
import 'package:wb_academy/l10n/texts.dart';
import 'package:wb_academy/video/file_player.dart';

import 'auth/sign_in_steps.dart';
import 'both_phones.dart';
import 'fake_accounts.dart';
import 'fake_contents.dart';
import 'fake_courses.dart';
import 'fake_google.dart';
import 'fake_lms.dart';
import 'fake_player.dart';
import 'fake_web_view.dart';
import 'open_app.dart';
import 'wait_for.dart';

/// Tests every screen as on an iPhone and as on Android, in every language,
/// light and dark, on a [screen] of that many points. [check] runs on each of
/// them. Add each new screen to the walk below.
void testEveryScreen(
  String description, {
  required Size screen,
  required double textScale,
  required Future<void> Function(WidgetTester) check,
}) {
  late FakeAccounts accounts;

  setUp(() async {
    useNewPhone();
    final lms = await FakeLms.start();
    accounts = FakeAccounts();
    _giveAssignments(accounts);
    accounts.courses.others.add(_toBegin);
    (accounts.courses.others.first['course']! as Map)['end'] = _longAgo;
    _fillCourse(accounts);
    lms.answer = accounts.answer;
    FakeGoogle.install().picks = (email: 'pema@example.org', name: 'Pema');
  });

  for (final locale in Texts.supportedLocales) {
    for (final brightness in Brightness.values) {
      testWidgets('$description, in "$locale", ${brightness.name}', (
        tester,
      ) async {
        tester.view.physicalSize = screen;
        tester.view.devicePixelRatio = 1;
        final phone = tester.platformDispatcher;
        phone.textScaleFactorTestValue = textScale;
        phone.platformBrightnessTestValue = brightness;
        phone.localesTestValue = [locale];
        addTearDown(tester.view.reset);
        addTearDown(phone.clearAllTestValues);

        await _walk(tester, lookupTexts(locale), accounts, check);
      }, variant: bothPhones);
    }
  }
}

const _aloud = 'Reading aloud, slowly and clearly';

const _transcript = '''
1
00:00:01,000 --> 00:00:05,000
བཀྲ་ཤིས་བདེ་ལེགས། Welcome.

2
00:00:05,000 --> 00:00:20,000
Today we read the verses that the teacher recited, slowly and clearly.
''';

const _longAgo = '2026-01-05T12:00:00Z';

/// Gives the courses long names inside, a late assignment, and grades.
void _fillCourse(FakeAccounts accounts) {
  final reading = FakeBlock.text(done: true);
  final homework = FakeBlock.subsection(
    'Writing about what the verses mean to you',
    kind: 'Homework',
    due: _longAgo,
    [
      FakeBlock.unit('Questions', [FakeBlock.problem()]),
    ],
  );
  accounts.contents
    ..sections = [
      FakeBlock.section('Before the course begins', [
        FakeBlock.subsection('How everything works', [
          FakeBlock.unit('Welcome', [FakeBlock.video('Welcome', done: true)]),
        ]),
      ]),
      FakeBlock.section('སློབ་ཚན་དང་པོ། The first week of the course', [
        FakeBlock.subsection('Reading the opening verses together', [
          FakeBlock.unit('བྱིས་སྒྲུང་ཚད་ལྡན་འབྲི་སྟངས། An introduction', [
            reading,
            // One of our own.
            FakeBlock.video(
              'A greeting',
              done: true,
              youTube: null,
              file: 'https://example.org/greeting.mp4',
            ),
            FakeBlock.video(
              _aloud,
              transcripts: {'en': _transcript, 'bo': _transcript},
            ),
          ]),
        ]),
        homework,
        FakeBlock.subsection(
          'Going further with the verses',
          isLocked: true,
          lockedBy: homework,
          [
            FakeBlock.unit('Discussion', [FakeBlock.discussion()]),
          ],
        ),
      ]),
    ]
    ..last = reading
    ..grade = 0.27;
}

/// A course that can't be opened yet.
final _toBegin = FakeCourses.toBegin(
  'སློབ་ཚན་གསར་པ། བསྒྲུབས་རྒྱུད་སྒྲུབ་བརྒྱུད།',
);

/// Gives the current course assignments: one is next, and two are late.
void _giveAssignments(FakeAccounts accounts) {
  Map<String, Object?> due(String name, int days) => {
    'title': name,
    'date': DateTime.now().add(Duration(days: days)).toUtc().toIso8601String(),
    'complete': false,
  };
  accounts.courses.current!['course_assignments'] = {
    'past_assignments': [due('Homework 1', -5), due('Homework 2', -3)],
    'future_assignments': [
      due('སྦྱོང་ཚན་གསུམ་པ། བསྒྲུབས་རྒྱུད་སྒྲུབ་བརྒྱུད།', 4),
    ],
  };
}

/// No text has the red letters with yellow lines that Flutter gives to one that
/// nobody gave a style. It happens on pages of an iPhone's own kind.
void _expectStyled(WidgetTester tester) => expect(
  [
    for (final text in tester.widgetList<RichText>(find.byType(RichText)))
      if (text.text.style?.decorationStyle == TextDecorationStyle.double)
        text.text.toPlainText(),
  ],
  isEmpty,
  reason: 'These texts have no style',
);

Future<void> _walk(
  WidgetTester tester,
  Texts texts,
  FakeAccounts accounts,
  Future<void> Function(WidgetTester) checkScreen,
) async {
  Future<void> check() async {
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    _expectStyled(tester);
    await checkScreen(tester);
  }

  Future<void> tap(Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await check();
  }

  /// Moves the page until [finder] is on the screen, [down] or up.
  Future<void> moveTo(Finder finder, {double down = 200}) async {
    await tester.scrollUntilVisible(
      finder,
      down,
      scrollable: find.byType(Scrollable).hitTestable().first,
    );
    await tester.pumpAndSettle();
  }

  await openApp(tester, 'staging');
  await waitFor(tester, 'Server connected');
  await check();

  await tap(findAppIcon(AppIcon.language));
  await tap(findAppIcon(AppIcon.chosen));

  // Creating an account.
  final create = find.text(texts.authorizationSignUpCreateAccountBtn);
  await tester.ensureVisible(create);
  await tester.tap(create);
  await waitUntil(tester, () => find.byType(TextBox).evaluate().isNotEmpty);
  await check();
  await tap(find.text(texts.authorizationSignUpShowFields));
  await tap(findAppIcon(AppIcon.choices).first);
  await tap(findAppIcon(AppIcon.chosen));
  await tap(find.byType(MainButton));
  expect(find.text(texts.authorizationSignUpMissing), findsNWidgets(4));
  await tap(find.byType(GoBack));

  // Creating an account with one from Google.
  await tap(find.text(texts.coreSignInLogInBtn));
  final google = find.text(texts.authorizationContinueWithProvider('Google'));
  await tester.ensureVisible(google);
  await tester.tap(google);
  await waitUntil(
    tester,
    () => find.text('pema@example.org').evaluate().isNotEmpty,
  );
  await check();
  await tester.enterText(find.byType(TextBox).at(1), 'pema');
  await tester.ensureVisible(find.byType(MainButton));
  await tester.tap(find.byType(MainButton));
  await waitFor(tester, texts.authorizationSignUpAccountRefused('Google'));
  await check();
  await tap(find.byType(GoBack));

  await tap(find.text(texts.coreSignInLogInBtn));
  await tap(find.byType(MainButton));
  expect(
    find.text(texts.authorizationSignInEnterEmailOrUsername),
    findsOneWidget,
  );

  // Asking for a new password.
  await tap(find.text(texts.authorizationSignInForgotPassBtn));
  await tap(find.byType(MainButton));
  expect(
    find.text(texts.authorizationErrorInvalidEmailAddress),
    findsOneWidget,
  );
  await tester.enterText(find.byType(TextBox), 'tashi@example.org');
  await tester.ensureVisible(find.byType(MainButton));
  await tester.tap(find.byType(MainButton));
  await waitFor(tester, texts.authorizationForgotCheckTitle);
  await check();
  await tap(find.byType(MainButton));

  await tester.enterText(find.byType(TextBox).first, 'tashi');
  await tester.enterText(find.byType(TextBox).last, 'wrong');
  await tap(findAppIcon(AppIcon.show));
  await tester.ensureVisible(find.byType(MainButton));
  await tester.tap(find.byType(MainButton));
  await waitFor(tester, texts.coreErrorInvalidCredentials);
  await check();

  await signIn(tester);
  await waitForLearn(tester);
  await check();

  /// Goes back to a page that asks the server again.
  Future<void> goBack() async {
    await tapAndWait(tester, find.byType(GoBack));
    await check();
  }

  /// Goes to a page with a video. A sign turns there until the player has come.
  Future<void> tapToVideo(Finder finder) async {
    // In the middle, where nothing lies over it.
    await Scrollable.maybeOf(tester.element(finder))?.position
        .ensureVisible(tester.renderObject(finder), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await letRequestsFinish(tester);
    FakeWebView.current.video?.arrive();
    FakePlayer.current.file?.arrive();
    await check();
  }

  // The current course and the others.
  await tapAndWait(tester, find.text(currentCourse));
  await check();
  final next = iconAction(texts.courseAccessibilityCarouselNextSlideButton);
  var cards = 1;
  while (true) {
    await moveTo(next);
    if (tester.widget<IconAction>(next).onPressed == null) break;
    await tap(next);
    cards++;
    if (cards != 2) continue;
    // This one has the next video, which opens among the others.
    await moveTo(find.text(_aloud));
    await tapToVideo(find.text(_aloud));
    await goBack();
  }
  expect(cards, 4);
  await moveTo(find.byType(MainButton), down: -200);

  // A lesson, first without internet, and one that the app can't show.
  FakeWebView.current.loads = (_) => Loads.nothing;
  await tapAndWait(tester, find.byType(MainButton));
  await check();
  FakeWebView.current.loads = (_) => Loads.lesson;
  await tapAndWait(tester, find.text(texts.coreViewSnackbarTryAgainBtn));
  await check();
  FakeWebView.current.fillIn();
  await tap(find.text(texts.courseCoursewareNext));
  await tap(find.text(texts.courseCoursewareStay));
  FakeWebView.current.arrive();
  FakeWebView.current.complete(accounts.contents.idOf(accounts.contents.last!));
  // Two videos. The first is our own, and its buttons stay while it is paused.
  await tapToVideo(find.text(texts.courseCoursewareNext));
  Finder button(String label) => iconAction(label).hitTestable();
  if (button(texts.courseVideoPause).evaluate().isEmpty) {
    await tester.tapAt(tester.getCenter(find.byType(FilePlayer)));
    await tester.pump(const Duration(milliseconds: 300));
  }
  await tester.tap(button(texts.courseVideoPause));
  await check();
  await tap(button(texts.courseVideoSpeed));
  await tap(findAppIcon(AppIcon.chosen));
  await tap(button(texts.courseVideoFullScreen));
  await tap(button(texts.courseVideoExitFullScreen));

  // The second has a transcript, and then doesn't play.
  await tapToVideo(find.text(texts.courseCoursewareNext));
  FakeWebView.current.video!.play(7);
  await check();
  await tap(findAppIcon(AppIcon.language).hitTestable());
  await tap(findAppIcon(AppIcon.chosen));
  FakeWebView.current.video!.fail('notAllowed');
  await check();
  await tap(find.text(texts.courseCoursewareFinish));
  await tapAndWait(tester, find.text(texts.courseCoursewareBackToOutline));
  await check();

  final content = find.text(texts.courseCourseContainerContent);
  await moveTo(content);
  await tap(content);

  // What is in it, by list. Two of them hide what is completed at first.
  final completed = find.text(
    texts.courseCourseProgressViewCompleted,
    skipOffstage: false,
  );
  for (final (list, hides) in [
    (texts.courseCourseContentAssignments, false),
    (texts.courseCourseContentVideos, true),
    (texts.courseCourseContentAll, false),
  ]) {
    // Apple's switch has a second one of each, which nobody sees.
    await tap(find.text(list, skipOffstage: false).first);
    expect(completed, hides ? findsOneWidget : findsNothing);
    if (hides) await tap(completed);
  }
  Future<void> open(String name) async {
    await moveTo(find.text(name));
    await tap(find.text(name));
  }

  await open('Reading the opening verses together');
  await goBack();
  await open('Going further with the verses');
  await tap(find.text(texts.courseLockedContentGoToPrerequisite));
  expect(find.text('Questions'), findsOneWidget);
  for (var pages = 0; pages < 3; pages++) {
    await goBack();
  }

  // One that has ended.
  final ended = find.text(
    (accounts.courses.others.first['course']! as Map)['name'] as String,
    skipOffstage: false,
  );
  await tapAndWait(tester, ended);
  expect(
    find.text(texts.courseCourseHomeEnded, skipOffstage: false),
    findsOneWidget,
  );
  await check();
  await goBack();
  await moveTo(find.text('testing audio'));
  await check();

  // All the courses, one that can't be opened, and a filter without any.
  final all = find.text(
    texts.dashboardLearnViewAllCourses(5),
    skipOffstage: false,
  );
  await tester.ensureVisible(all);
  await tester.pumpAndSettle();
  await tester.tap(all);
  await letRequestsFinish(tester);
  await check();
  final locked = find.text((_toBegin['course']! as Map)['name'] as String);
  await moveTo(locked);
  await tap(locked);
  expect(
    find.text(texts.courseOutlineCourseHasntStarted, skipOffstage: false),
    findsOneWidget,
  );
  await goBack();
  await tap(
    find.text(texts.dashboardLearnCategoryCompleted, skipOffstage: false),
  );
  expect(
    find.text(texts.dashboardLearnNoCoursesViewNoCompletedCourses),
    findsOneWidget,
  );
  await goBack();

  // The server has trouble.
  accounts.courses.trouble = 500;
  await openApp(tester, 'staging');
  await waitFor(tester, texts.coreErrorUnknownError);
  await letRequestsFinish(tester);
  await check();

  // No courses.
  accounts.courses
    ..trouble = null
    ..current = null
    ..others.clear();
  await openApp(tester, 'staging');
  await waitFor(tester, texts.dashboardEmptySubtitle);
  await letRequestsFinish(tester);
  await check();

  await tap(tabs.last);
  expect(find.text('Tashi Dolma བཀྲ་ཤིས།'), findsOneWidget);

  await tester.ensureVisible(findAppIcon(AppIcon.about));
  await tester.pumpAndSettle();
  await tester.tap(findAppIcon(AppIcon.about));
  await waitFor(tester, 'Cormorant Garamond');
  await check();
  final translations = find.ancestor(
    of: find.text('Open edX translations'),
    matching: find.byWidgetPredicate(
      (it) => it is ListTile || it is CupertinoRow,
    ),
  );
  // Further down on a small phone.
  if (translations.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      translations,
      200,
      scrollable: find.byType(Scrollable).hitTestable(),
    );
  }
  await tap(translations);
  // One licence has a page of its own, except on an Android tablet, which shows
  // it beside the list.
  while (findAppIcon(AppIcon.back).evaluate().isNotEmpty) {
    await tap(findAppIcon(AppIcon.back));
  }

  await tap(findAppIcon(AppIcon.theme));
  await tap(findAppIcon(AppIcon.chosen));

  await tap(find.text(texts.coreAlertLogout));
  await tap(find.text(texts.coreAlertCancel));
}
