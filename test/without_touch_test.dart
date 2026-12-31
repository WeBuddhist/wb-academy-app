import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wb_academy/core/parts/buttons.dart';
import 'package:wb_academy/core/parts/next_page.dart';
import 'package:wb_academy/core/parts/page_tabs.dart';
import 'package:wb_academy/l10n/texts.dart';

import 'auth/sign_in_steps.dart';
import 'both_phones.dart';
import 'course/course_steps.dart' show choose, openContent;
import 'fake_accounts.dart';
import 'fake_courses.dart';
import 'fake_lms.dart';
import 'open_app.dart';
import 'voice_over.dart';
import 'wait_for.dart';

/// For someone who uses the app with a screen reader or a keyboard.
void main() {
  late FakeAccounts accounts;
  late FakeCourses courses;

  setUp(() async {
    useNewPhone();
    accounts = FakeAccounts();
    courses = accounts.courses;
    (await FakeLms.start()).answer = accounts.answer;
  });

  /// Signs in and opens the Learn tab, on a [screen] of that many points.
  Future<void> openLearn(
    WidgetTester tester, {
    Size screen = const Size(390, 1200),
  }) async {
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await openSignInScreen(tester);
    await signIn(tester);
    await waitForLearn(tester);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  group('a screen reader', () {
    void expectHeading(WidgetTester tester, Finder title, {int level = 1}) =>
        expect(
          tester.getSemantics(title).getSemanticsData().headingLevel,
          level,
          reason: '$title',
        );

    testWidgets('can jump to the title of each page', (tester) async {
      tester.view.physicalSize = const Size(390, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await openApp(tester, 'staging');
      await waitFor(tester, 'Server connected');
      expectHeading(tester, find.textContaining('Buddhist studies'));
      await tester.tap(find.text('Create account'));
      await waitFor(tester, 'Full Name');
      await tester.pumpAndSettle();
      expectHeading(tester, find.text('Create account').first);

      await openLearn(tester);
      expectHeading(tester, find.text('Learn').first);
      expectHeading(tester, find.text('Courses'), level: 2);
      await tapAndWait(tester, find.text(currentCourse));
      expectHeading(tester, find.text(currentCourse));
      await tap(tester, find.byType(GoBack));
      await goToAllCourses(tester);
      expectHeading(tester, find.text('All Courses'));
      await tap(tester, find.byType(GoBack));
      // The Learn tab asks again.
      await letRequestsFinish(tester);

      await tap(tester, tabs.last);
      expectHeading(tester, find.text('Profile').first);
      await tap(tester, find.text('Theme'));
      expectHeading(tester, find.text('Theme').last);
    }, variant: bothPhones);

    testWidgets('of an Android phone is told which page opens', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: Texts.localizationsDelegates,
          home: NextPage(from: 'Learn', title: 'Page', slivers: (_) => []),
        ),
      );
      final title = find.text('Page');
      expect(
        tester.getSemantics(title),
        isSemantics(label: 'Page', namesRoute: true),
      );
      expectHeading(tester, title);
    });

    testWidgets('of an Android phone says each time that it failed', (
      tester,
    ) async {
      useTalkBack(tester);
      courses.trouble = 500;
      await openLearn(tester);
      const problem = 'Something went wrong';
      final first = tester.getSemantics(find.text(problem));
      expect(first, isSemantics(label: problem, isLiveRegion: true));

      await tester.tap(find.text('Try Again'));
      await tester.pump();
      await letRequestsFinish(tester);
      await tester.pumpAndSettle();
      // It says only what is new to it.
      final second = tester.getSemantics(find.text(problem));
      expect(second, isSemantics(label: problem, isLiveRegion: true));
      expect(second.id, isNot(first.id));
    });

    testWidgets('says that a course can be pressed', (tester) async {
      await openLearn(tester);
      expect(
        tester.getSemantics(find.text('The Way of Bodhisattva')),
        isSemantics(
          label: 'The Way of Bodhisattva',
          isButton: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSemantics(find.text(currentCourse)),
        isSemantics(isButton: true, hasTapAction: true),
      );
    }, variant: bothPhones);

    testWidgets('says what the marks on the card of a course mean', (
      tester,
    ) async {
      courses.others = [
        FakeCourses.toBegin('To begin'),
        FakeCourses.joined('Going on', progress: (3, 8)),
      ];
      await openLearn(tester);
      await goToAllCourses(tester);
      for (final (course, label) in [
        ('To begin', 'To begin\nCourse Starts Mar 5, 2099\nLocked'),
        (
          'Going on',
          'Going on\nCourse Starts Sep 26, 2023\n3 of 8 assignments completed',
        ),
      ]) {
        expect(
          tester.getSemantics(find.text(course)),
          isSemantics(label: label, isButton: true, hasTapAction: true),
        );
      }
    }, variant: bothPhones);

    testWidgets('says which filter is chosen', (tester) async {
      await openLearn(tester);
      await goToAllCourses(tester);
      await tap(tester, find.text('In Progress'));
      for (final (filter, chosen) in [('All', false), ('In Progress', true)]) {
        expect(
          tester.getSemantics(find.text(filter)),
          isSemantics(
            label: filter,
            isButton: true,
            hasTapAction: true,
            isSelected: chosen,
          ),
        );
      }
    }, variant: bothPhones);

    testWidgets('can use the contents of a course', (tester) async {
      await openContent(tester);
      for (final (list, chosen) in [('All', true), ('Videos', false)]) {
        expect(
          tester.getSemantics(find.text(list)),
          isSemantics(
            label: list,
            isButton: true,
            hasTapAction: true,
            isSelected: chosen,
          ),
        );
      }
      expect(find.semantics.byLabel('0 of 2 sections completed'), findsOne);
      for (final isOpen in [true, false]) {
        expect(
          tester.getSemantics(find.text('Week 1')),
          isSemantics(
            label: 'Week 1\n0 of 2 complete',
            isButton: true,
            hasTapAction: true,
            hasExpandedState: true,
            isExpanded: isOpen,
          ),
        );
        if (isOpen) await choose(tester, 'Week 1');
      }
      await choose(tester, 'Week 1');
      await choose(tester, 'Getting started');
      expectHeading(tester, find.text('Getting started'));
      expect(
        tester.getSemantics(find.text('Welcome')),
        isSemantics(
          label: 'Welcome\nCompleted',
          isButton: true,
          hasTapAction: true,
        ),
      );
      await tap(tester, find.byType(GoBack));
      await choose(tester, 'Assignments');
      expectHeading(tester, find.text('Homework'), level: 2);
    }, variant: bothPhones);

    testWidgets('finds nothing without a name on a wide screen', (
      tester,
    ) async {
      courses.current!['course_progress'] = {
        'assignments_completed': 0,
        'total_assignments_count': 0,
      };
      await openLearn(tester, screen: const Size(1180, 820));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    }, variant: bothPhones);

    testWidgets('says how far the learner is on a wide screen too', (
      tester,
    ) async {
      await openLearn(tester, screen: const Size(1180, 820));
      expect(
        find.semantics.byLabel(RegExp('1 of 37 assignments completed')),
        findsOne,
      );
    }, variant: bothPhones);

    testWidgets('of an iPhone is told once what went wrong', (tester) async {
      useVoiceOver(tester);
      await openSignInScreen(tester);
      await signIn(tester, password: 'wrong');
      const mistake = 'Wrong email, username or password';
      await waitFor(tester, mistake);
      await tester.pumpAndSettle();
      expect(announced(tester), [mistake]);
      // The iPhone would say this one by itself.
      expect(
        tester.getSemantics(find.text(mistake)),
        isSemantics(isLiveRegion: false),
      );
    }, variant: onIPhone);

    testWidgets('says nothing about a page that is not open', (tester) async {
      useVoiceOver(tester);
      await openLearn(tester);
      for (final leave in [tabs.last, find.text(currentCourse)]) {
        courses
          ..holds = Completer()
          ..trouble = 500;
        final asked = courses.asked;
        await openApp(tester, 'staging');
        await waitFor(tester, currentCourse);
        await waitUntil(tester, () => courses.asked > asked);
        await tapAndWait(tester, leave);
        announced(tester);

        courses.holds!.complete();
        await letRequestsFinish(tester);
        await tester.pumpAndSettle();
        expect(announced(tester), isEmpty);
      }
    }, variant: onIPhone);

    testWidgets('of an iPhone is told that a sheet has opened', (tester) async {
      await openLearn(tester);
      await tap(tester, tabs.last);
      await tap(tester, find.text('Theme'));
      final title = tester.getSemantics(find.text('Theme').last);
      expect(title, isSemantics(label: 'Theme', namesRoute: true));
      var around = title.parent;
      while (around != null &&
          !around.getSemanticsData().flagsCollection.scopesRoute) {
        around = around.parent;
      }
      expect(around, isNotNull);
    }, variant: onIPhone);
  });

  group('a keyboard', () {
    /// Goes on to the next thing to press until [found], and presses it.
    Future<void> pressWithKeyboard(
      WidgetTester tester,
      bool Function(FocusNode focus) found,
    ) async {
      for (var step = 0; step < 30; step++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        if (found(FocusManager.instance.primaryFocus!)) break;
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
    }

    /// Whether what has the focus is, or is in, the thing with that [text].
    bool Function(FocusNode) isAt(String text) =>
        (focus) => find
            .descendant(
              of: find.byElementPredicate((it) => it == focus.context),
              matching: find.text(text),
            )
            .evaluate()
            .isNotEmpty;

    /// The line around what has the focus, if [thing] is inside it.
    Finder lineAround(Finder thing) => find.ancestor(
      of: thing,
      matching: find.byWidgetPredicate(
        (it) =>
            it is DecoratedBox &&
            it.position == DecorationPosition.foreground &&
            it.decoration is ShapeDecoration &&
            ((it.decoration as ShapeDecoration).shape as OutlinedBorder)
                    .side
                    .width ==
                3,
      ),
    );

    testWidgets('leads to the tabs, the settings and their choices', (
      tester,
    ) async {
      await openLearn(tester);
      await pressWithKeyboard(tester, isAt('Profile'));
      expect(find.text('Log out'), findsOneWidget);
      await pressWithKeyboard(tester, isAt('Theme'));
      await pressWithKeyboard(tester, isAt('Dark'));
      expect(find.text('Dark'), findsOneWidget);
      expect(find.text('Light'), findsNothing);
    }, variant: bothPhones);

    testWidgets('leads to the filters', (tester) async {
      await openLearn(tester);
      await goToAllCourses(tester);
      await pressWithKeyboard(tester, isAt('Completed'));
      expect(find.text('No Completed Courses'), findsOneWidget);
    }, variant: bothPhones);

    testWidgets('leads through the contents of a course', (tester) async {
      await openContent(tester);
      await pressWithKeyboard(tester, isAt('Week 1'));
      expect(find.text('Getting started'), findsNothing);
      if (defaultTargetPlatform == TargetPlatform.android) {
        await pressWithKeyboard(tester, isAt('Videos'));
      } else {
        // Apple's own are one stop, and the arrows lead from one to the next.
        await pressWithKeyboard(tester, isAt('All'));
        expect(lineAround(find.text('Videos')), findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
      }
      expect(find.text('1/2 Completed'), findsOneWidget);
    }, variant: bothPhones);

    testWidgets('leads to the answers of an alert', (tester) async {
      await openLearn(tester);
      await tap(tester, tabs.last);
      await pressWithKeyboard(tester, isAt('Log out'));
      expect(find.text('Cancel'), findsOneWidget);
      await pressWithKeyboard(tester, isAt('Cancel'));
      expect(find.text('Cancel'), findsNothing);
      expect(find.text('Log out'), findsOneWidget);
    }, variant: bothPhones);

    testWidgets('leads through the whole page before the tabs', (tester) async {
      await openLearn(tester, screen: const Size(375, 667));
      Future<bool> comesTo(String text) async {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        return isAt(text)(FocusManager.instance.primaryFocus!);
      }

      var steps = 0;
      while (!await comesTo('Resume Course')) {
        expect(++steps, lessThan(10));
      }
      expect(await comesTo('View All Courses (4)'), isTrue);
      expect(await comesTo('The Way of Bodhisattva'), isTrue);
    }, variant: bothPhones);

    testWidgets('leads to a course, with a line around it', (tester) async {
      await openLearn(tester);
      for (final name in [currentCourse, 'The Way of Bodhisattva']) {
        while (true) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pumpAndSettle();
          if (isAt(name)(FocusManager.instance.primaryFocus!)) break;
        }
        expect(lineAround(find.text(name)), findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await letRequestsFinish(tester);
        await tester.pumpAndSettle();
        expect(find.byType(NextPage), findsOneWidget);
        await tapAndWait(tester, find.byType(GoBack));
      }
    }, variant: bothPhones);

    testWidgets('leads to the current course only once', (tester) async {
      await openLearn(tester, screen: const Size(1180, 820));
      for (var step = 0; step < 12; step++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        // Beside its name, on the half with the picture.
        final focus = FocusManager.instance.primaryFocus!;
        expect(isAt('1 of 37 assignments completed')(focus), isFalse);
      }
    }, variant: bothPhones);
  });

  for (final (how, move) in [
    (
      'a screen reader',
      (WidgetTester tester) async {
        tester.renderObject(find.text('Log out')).showOnScreen();
      },
    ),
    (
      'a keyboard',
      (WidgetTester tester) async {
        final row = find.text('Log out');
        for (var step = 0; step < 30; step++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pumpAndSettle();
          final at = find.byElementPredicate(
            (it) => it == FocusManager.instance.primaryFocus!.context,
          );
          if (find.descendant(of: at, matching: row).evaluate().isNotEmpty) {
            return;
          }
        }
        fail('The keyboard never got there');
      },
    ),
  ]) {
    testWidgets('what $how moves to stays clear of the tabs', (tester) async {
      await openLearn(tester, screen: const Size(390, 600));
      await tap(tester, tabs.last);
      final row = find.text('Log out');
      final bar = tester.getTopLeft(find.byType(PageTabs)).dy;
      expect(tester.getBottomLeft(row).dy, greaterThan(bar));

      await move(tester);
      await tester.pumpAndSettle();
      expect(tester.getBottomLeft(row).dy, lessThanOrEqualTo(bar));
    }, variant: bothPhones);
  }

  testWidgets('what a screen reader goes back to is not behind the bar at the '
      'top', (tester) async {
    courses.others = [
      for (var i = 1; i <= 20; i++) FakeCourses.joined('Course $i'),
    ];
    await openLearn(tester, screen: const Size(390, 600));
    await goToAllCourses(tester);
    await tester.fling(find.text('Course 1'), const Offset(0, -400), 1000);
    await tester.pumpAndSettle();
    final filter = find.text('In Progress', skipOffstage: false);
    final bar = tester.getBottomLeft(find.byType(GoBack)).dy;
    expect(tester.getTopLeft(filter).dy, lessThan(bar));

    tester.renderObject(filter).showOnScreen();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(filter).dy, greaterThanOrEqualTo(bar));
  }, variant: bothPhones);
}
