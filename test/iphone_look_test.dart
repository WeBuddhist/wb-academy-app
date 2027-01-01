import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wb_academy/core/parts/app_icon.dart';
import 'package:wb_academy/core/parts/buttons.dart';
import 'package:wb_academy/core/parts/next_page.dart';
import 'package:wb_academy/lesson/lesson_view.dart';

import 'auth/sign_in_steps.dart';
import 'both_phones.dart';
import 'course/course_steps.dart' show choose, openContent;
import 'fake_accounts.dart';
import 'fake_contents.dart';
import 'fake_courses.dart';
import 'fake_lms.dart';
import 'fake_web_view.dart';
import 'lesson/lesson_steps.dart' show beginWith, openTalk;
import 'lesson/transcript_test.dart' show english;
import 'open_app.dart';
import 'real_fonts.dart';
import 'wait_for.dart';

/// What only an iPhone has, see docs/adr/0004.
void main() {
  late FakeAccounts accounts;

  setUpAll(loadRealFonts);

  setUp(() async {
    useNewPhone();
    accounts = FakeAccounts();
    (await FakeLms.start()).answer = accounts.answer;
  });

  Future<void> signInOnTallScreen(WidgetTester tester) async {
    useTallScreen(tester);
    await openSignInScreen(tester);
    await signIn(tester);
  }

  Future<void> openThemes(WidgetTester tester) async {
    await signInOnTallScreen(tester);
    await openProfile(tester);
    await tester.tap(find.text('Theme'));
    await tester.pumpAndSettle();
    expect(find.text('Light'), findsOneWidget);
  }

  void expectClosedWithoutChoosing() {
    expect(find.text('Light'), findsNothing);
    expect(find.text('Same as phone'), findsOneWidget);
  }

  /// Nothing on the screen now is a part that Google's phones have. The cards of
  /// courses are ours, and the same on both.
  void expectNothingFromAndroid({bool hasCourses = false}) {
    final fromAndroid = find.byWidgetPredicate(
      (it) =>
          it is AppBar ||
          it is NavigationBar ||
          it is BackButton ||
          it is ButtonStyleButton ||
          it is IconButton ||
          it is TextField ||
          it is InputDecorator ||
          it is Checkbox ||
          it is ListTile ||
          it is BottomSheet ||
          it is SnackBar ||
          it is CircularProgressIndicator ||
          it is Slider ||
          it is RefreshIndicator ||
          it is RawChip ||
          (it is InkResponse && !hasCourses),
      description: 'parts from Android',
    );
    expect(fromAndroid, findsNothing);
  }

  testWidgets('Profile has Apple\'s parts, and none of Google\'s', (
    tester,
  ) async {
    await openThemes(tester);
    expect(find.byType(CupertinoListSection), findsWidgets);
    expectNothingFromAndroid();
  }, variant: onIPhone);

  testWidgets('Learn has none of Google\'s parts', (tester) async {
    accounts.courses.current!['course_assignments'] = {
      'past_assignments': [
        {
          'title': 'Homework',
          'date': '2024-03-05T12:00:00Z',
          'complete': false,
        },
      ],
      'future_assignments': <Object?>[],
    };
    await signInOnTallScreen(tester);
    await waitForLearn(tester);
    expect(find.text('Homework'), findsOneWidget);
    expect(find.byType(CupertinoListTile), findsOneWidget);
    expectNothingFromAndroid(hasCourses: true);
  }, variant: onIPhone);

  testWidgets('nor have the contents of a course', (tester) async {
    final homework = accounts.contents.sections.first.parts.last;
    homework.parts.single.parts.add(FakeBlock.discussion());
    await openContent(tester);
    for (final list in ['All', 'Videos', 'Assignments']) {
      await choose(tester, list);
      expectNothingFromAndroid();
    }
    await choose(tester, 'First homework');
    expectNothingFromAndroid();

    // A lesson, the question about an answer in it, what stands in for a lesson,
    // and the end of a subsection.
    await tapAndWait(tester, find.text('Questions'));
    expect(find.byType(LessonView), findsOneWidget);
    expectNothingFromAndroid();
    FakeWebView.current.fillIn();
    await tester.pumpAndSettle();
    await tapAndWait(tester, find.text('Next'));
    expect(find.text('Stay'), findsOneWidget);
    expectNothingFromAndroid();
    await tapAndWait(tester, find.text('Leave'));
    await tapAndWait(tester, find.text('Next'));
    expect(find.text('Open in browser'), findsOneWidget);
    expectNothingFromAndroid();
    await tapAndWait(tester, find.text('Finish'));
    expect(find.text('Back to outline'), findsOneWidget);
    expectNothingFromAndroid();
  }, variant: onIPhone);

  testWidgets('nor has a video with others above it', (tester) async {
    accounts.contents.sections.first.parts.first.parts.add(
      FakeBlock.unit('More', [
        FakeBlock.video(
          'The talk',
          transcripts: {'en': english, 'bo': english},
        ),
      ]),
    );
    await openContent(tester, 'Videos');
    await tester.ensureVisible(find.text('The talk'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('The talk'));
    await letRequestsFinish(tester);
    FakeWebView.current.video!.arrive();
    await tester.pumpAndSettle();
    expect(find.text('Welcome.'), findsOneWidget);
    expectNothingFromAndroid();
  }, variant: onIPhone);

  testWidgets('nor has a video of our own', (tester) async {
    beginWith(
      accounts.contents,
      FakeBlock.video(
        'The talk',
        youTube: null,
        file: 'https://example.org/talk.mp4',
      ),
    );
    await openTalk(tester);
    expect(iconAction('Full screen').hitTestable(), findsOneWidget);
    expect(find.byType(CupertinoSlider), findsOneWidget);
    expectNothingFromAndroid();
  }, variant: onIPhone);

  testWidgets('nor has the page with all courses', (tester) async {
    await signInOnTallScreen(tester);
    await waitForLearn(tester);
    await goToAllCourses(tester);
    expect(find.text('In Progress'), findsOneWidget);
    expectNothingFromAndroid(hasCourses: true);
  }, variant: onIPhone);

  testWidgets('the pages before sign-in have none of Google\'s parts', (
    tester,
  ) async {
    useTallScreen(tester);
    await openApp(tester, 'staging');
    await waitFor(tester, 'Server connected');
    expectNothingFromAndroid();

    await tester.tap(find.text('Create account'));
    await waitFor(tester, 'Show optional fields');
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoTextField), findsWidgets);
    expectNothingFromAndroid();
    await tester.tap(find.byType(GoBack));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expectNothingFromAndroid();
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    expectNothingFromAndroid();
  }, variant: onIPhone);

  testWidgets('the way back says where it leads', (tester) async {
    await signInOnTallScreen(tester);
    await waitForLearn(tester);
    await tapAndWait(tester, find.text(currentCourse));
    expectNothingFromAndroid();

    final back = find.byType(GoBack);
    expect(
      find.descendant(of: back, matching: find.text('Learn')),
      findsOneWidget,
    );
    expect(
      tester.getSemantics(
        find.descendant(of: back, matching: find.byType(Icon)),
      ),
      isSemantics(label: 'Back\nLearn', isButton: true, hasTapAction: true),
    );
    await tapAndWait(tester, back);
    expect(find.byType(NextPage), findsNothing);
  }, variant: onIPhone);

  testWidgets('the licences are a list, and each opens', (tester) async {
    await signInOnTallScreen(tester);
    await openProfile(tester);
    await tester.tap(find.text('Licenses'));
    await waitFor(tester, 'DM Sans');
    await tester.pumpAndSettle();
    expectNothingFromAndroid();

    await tester.tap(find.text('DM Sans'));
    await tester.pumpAndSettle();
    expect(find.textContaining('SIL Open Font License'), findsWidgets);
    expectNothingFromAndroid();
  }, variant: onIPhone);

  testWidgets('a sheet closes when it is pulled down', (tester) async {
    await openThemes(tester);
    await tester.fling(find.text('Theme').last, const Offset(0, 400), 2000);
    await tester.pumpAndSettle();
    expectClosedWithoutChoosing();
  }, variant: onIPhone);

  testWidgets('a sheet closes when the page behind it is touched', (
    tester,
  ) async {
    await openThemes(tester);
    await tester.tapAt(const Offset(200, 100));
    await tester.pumpAndSettle();
    expectClosedWithoutChoosing();
  }, variant: onIPhone);

  testWidgets('a sheet shows every choice in the largest text', (tester) async {
    await signInOnTallScreen(tester);
    await openProfile(tester);
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 62, bottom: 34);
    tester.view.viewPadding = const FakeViewPadding(top: 62, bottom: 34);
    tester.platformDispatcher.textScaleFactorTestValue = 53 / 17;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    final row = find.text('Theme');
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(find.text('Dark')).dy, lessThan(874 - 34));
  }, variant: onIPhone);

  testWidgets('a sheet has a button to close it', (tester) async {
    await openThemes(tester);
    final close = find.byIcon(CupertinoIcons.xmark);
    expect(
      tester.getSemantics(close),
      isSemantics(label: 'Close', isButton: true),
    );
    await tester.tap(close);
    await tester.pumpAndSettle();
    expectClosedWithoutChoosing();
  }, variant: onIPhone);

  testWidgets('VoiceOver says what a row is set to, and which choice is made', (
    tester,
  ) async {
    await signInOnTallScreen(tester);
    await openProfile(tester);
    expect(
      tester.getSemantics(find.text('Theme')),
      isSemantics(
        label: 'Theme\nSame as phone',
        isButton: true,
        hasTapAction: true,
      ),
    );
    await tester.tap(find.text('Theme'));
    await tester.pumpAndSettle();
    for (final (choice, chosen) in [('Same as phone', true), ('Dark', false)]) {
      expect(
        tester.getSemantics(find.text(choice).last),
        isSemantics(label: choice, isButton: true, isSelected: chosen),
      );
    }
    expect(findAppIcon(AppIcon.chosen), findsOneWidget);
  }, variant: onIPhone);

  test('screens leave the two looks to lib/core/parts', () {
    // What a part there draws, or a part there has instead.
    final ofOnePhone = RegExp(
      r'cupertino_ui\.dart|\bIcons\.|\b(NavigationBar|AppBar|BackButton'
      r'|AlertDialog|showDialog|showModalBottomSheet|SnackBar|RefreshIndicator'
      r'|CircularProgressIndicator|ListTile|CheckboxListTile|TextField'
      r'|InputDecorat\w+|FilledButton|OutlinedButton|TextButton|IconButton'
      r'|\w+Chip|showLicensePage|TabBar|SegmentedButton|Slider)\b',
    );
    final wrong = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            !file.path.startsWith('lib/core/parts/') &&
            // Sets the look of Material's parts.
            file.path != 'lib/core/theme.dart' &&
            ofOnePhone.hasMatch(file.readAsStringSync()))
          file.path,
    ];
    expect(wrong, isEmpty, reason: 'Use or add a part in lib/core/parts/');
  });
}
