import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wb_academy/core/parts/boxes.dart';
import 'package:wb_academy/core/parts/buttons.dart';
import 'package:wb_academy/core/pictures/course_picture.dart';
import 'package:wb_academy/learn/course_card.dart';

import '../auth/sign_in_steps.dart';
import '../both_phones.dart';
import '../fake_accounts.dart';
import '../fake_courses.dart';
import '../fake_lms.dart';
import '../open_app.dart';
import '../wait_for.dart';

void main() {
  late FakeLms lms;
  late FakeCourses courses;

  setUp(() async {
    useNewPhone();
    final accounts = FakeAccounts();
    lms = await FakeLms.start();
    lms.answer = accounts.answer;
    courses = accounts.courses;
  });

  /// Signs in and arrives at the courses, which the server may still hold back.
  Future<void> arrive(WidgetTester tester) async {
    useTallScreen(tester);
    await openSignInScreen(tester);
    await signIn(tester);
    await waitUntil(tester, () => home.evaluate().isNotEmpty);
    // The page before slides away.
    await tester.pump(const Duration(seconds: 1));
  }

  /// Signs in and waits for the learner's courses.
  Future<void> openLearn(WidgetTester tester) async {
    await arrive(tester);
    await waitForLearn(tester);
  }

  group('the current course', () {
    testWidgets('comes first, with how far they are and where to go on', (
      tester,
    ) async {
      await openLearn(tester);

      expect(
        tester.getTopLeft(find.text(currentCourse)).dy,
        lessThan(tester.getTopLeft(find.text('Courses')).dy),
      );
      expect(find.text('Course Starts Sep 26, 2023'), findsOneWidget);
      expect(find.text('1 of 37 assignments completed'), findsOneWidget);
      expect(find.text('2%'), findsOneWidget);
      expect(find.text('Resume Course'), findsOneWidget);
      expect(find.text('སྦྱོང་ཚན།'), findsOneWidget);
      expect(find.text('Start Course'), findsNothing);
      expect(find.textContaining('Assignment'), findsNothing);
    });

    testWidgets('can be started if the learner has done nothing in it yet', (
      tester,
    ) async {
      courses.current!
        ..['course_status'] = null
        ..['course_progress'] = {
          'assignments_completed': 0,
          'total_assignments_count': 0,
        };
      await openLearn(tester);

      expect(find.text('Start Course'), findsOneWidget);
      expect(find.text('Resume Course'), findsNothing);
      // Nothing to measure.
      expect(find.textContaining('completed'), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    });

    testWidgets('says when it ends, or that it has', (tester) async {
      final course = courses.current!['course']! as Map<String, Object?>;
      course['end'] = '2100-03-05T12:00:00Z';
      await openLearn(tester);
      expect(find.text('Course Ends Mar 5, 2100'), findsOneWidget);
      expect(find.textContaining('Course Starts'), findsNothing);

      course['end'] = '2024-03-05T12:00:00Z';
      await openApp(tester, 'staging');
      await waitForLearn(tester);
      expect(find.text('Course Ended Mar 5, 2024'), findsOneWidget);
    });

    testWidgets('says when it starts if that is still to come', (tester) async {
      (courses.current!['course']! as Map<String, Object?>)
        ..['start'] = '2099-03-05T12:00:00Z'
        ..['end'] = '2100-03-05T12:00:00Z';
      await openLearn(tester);

      expect(find.text('Course Starts Mar 5, 2099'), findsOneWidget);
      expect(find.textContaining('Course Ends'), findsNothing);
    });

    testWidgets('says when it starts in the words of the staff', (
      tester,
    ) async {
      (courses.current!['course']! as Map<String, Object?>)
        ..['start_type'] = 'string'
        ..['start_display'] = 'Spring'
        // What the server says if staff gave words alone.
        ..['start'] = '2030-01-01T00:00:00Z';
      await openLearn(tester);

      expect(find.text('Course Starts Spring'), findsOneWidget);
    });

    testWidgets('has no date if staff gave it none', (tester) async {
      // The server then says 2030.
      courses.current = {
        ...courses.current!,
        'course': courses.others.first['course'],
      };
      await openLearn(tester);

      expect(find.text('The Way of Bodhisattva'), findsWidgets);
      expect(find.textContaining('2030'), findsNothing);
      expect(find.textContaining('Course Starts'), findsNothing);
    });
  });

  group('assignments', () {
    /// What the server says about an assignment that is due in [days].
    Map<String, Object?> assignment(
      String title,
      int days, {
      bool complete = false,
    }) {
      final now = DateTime.now();
      final due = days == 0
          ? DateTime(now.year, now.month, now.day, 23, 59, 59)
          : DateTime(now.year, now.month, now.day + days, 12);
      return {
        'assignment_type': 'Homework',
        'complete': complete,
        'date': due.toUtc().toIso8601String(),
        'date_type': 'assignment-due-date',
        'description': '',
        'learner_has_access': true,
        'link': '',
        'link_text': '',
        'title': title,
        'extra_info': null,
        'first_component_block_id': '',
      };
    }

    void give({
      List<Map<String, Object?>> past = const [],
      List<Map<String, Object?>> next = const [],
    }) => courses.current!['course_assignments'] = {
      'past_assignments': past,
      'future_assignments': next,
    };

    /// The day [days] from now, as in `Mar 5, 2027`.
    String day(int days) {
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ];
      final now = DateTime.now();
      final date = DateTime(now.year, now.month, now.day + days);
      return '${months[date.month - 1]} ${date.day}, ${date.year}';
    }

    for (final (days, due) in [
      (0, 'Due Today'),
      (1, 'Due Tomorrow'),
      (9, 'Due in 9 Days: ${day(9)}'),
    ]) {
      testWidgets('the next one says "$due"', (tester) async {
        give(next: [assignment('Homework 1', days)]);
        await openLearn(tester);

        expect(find.text('Homework 1'), findsOneWidget);
        expect(find.text(due), findsOneWidget);
      });
    }

    testWidgets('several on the same day are counted', (tester) async {
      give(next: [assignment('Homework 1', 3), assignment('Homework 2', 3)]);
      await openLearn(tester);

      expect(find.text('2 Assignments Due ${day(3)}'), findsOneWidget);
      expect(find.text('Homework 1'), findsNothing);
    });

    // Its day is another than the learner's.
    testWidgets('one of the day after is not counted, though the server names '
        'it', (tester) async {
      give(next: [assignment('Homework 1', 3), assignment('Homework 2', 4)]);
      await openLearn(tester);

      expect(find.text('Homework 1'), findsOneWidget);
      expect(find.text('Due in 3 Days: ${day(3)}'), findsOneWidget);
    });

    testWidgets('one that is late has its name', (tester) async {
      give(past: [assignment('Homework 1', -2)]);
      await openLearn(tester);

      expect(find.text('Homework 1'), findsOneWidget);
      expect(find.text('1 Past Due Assignment'), findsOneWidget);
    });

    testWidgets('finished ones are not late', (tester) async {
      give(
        past: [
          assignment('Homework 1', -9, complete: true),
          assignment('Homework 2', -4),
          assignment('Homework 3', -2),
        ],
        next: [assignment('Homework 4', 1)],
      );
      await openLearn(tester);

      expect(find.text('2 Past Due Assignments'), findsOneWidget);
      expect(find.text('Homework 4'), findsOneWidget);
    });

    testWidgets('no assignments are mentioned once all are finished', (
      tester,
    ) async {
      give(past: [assignment('Homework 1', -9, complete: true)]);
      await openLearn(tester);

      expect(find.textContaining('Assignment'), findsNothing);
      expect(find.text('Homework 1'), findsNothing);
    });
  });

  group('the other courses', () {
    testWidgets('follow, each with its name', (tester) async {
      await openLearn(tester);

      expect(find.text('Courses'), findsOneWidget);
      expect(find.text('The Way of Bodhisattva'), findsOneWidget);
      expect(find.text('testing audio'), findsOneWidget);
    });

    testWidgets('are not mentioned if there are none', (tester) async {
      courses.others.clear();
      await openLearn(tester);

      expect(find.text(currentCourse), findsOneWidget);
      expect(find.text('Courses'), findsNothing);
    });

    testWidgets('a course the app cannot read does not hide the rest', (
      tester,
    ) async {
      courses.others.insert(0, {'course': null});
      await openLearn(tester);

      expect(find.text('The Way of Bodhisattva'), findsOneWidget);
    });
  });

  /// Pulls the page down and lets go.
  Future<void> pullDown(WidgetTester tester) async {
    await tester.fling(find.text('Learn').first, const Offset(0, 400), 1000);
    // First the page comes to rest, then the sign that the app is asking.
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await letRequestsFinish(tester);
    await tester.pumpAndSettle();
  }

  testWidgets('pulling down asks for the newest courses', (tester) async {
    await openLearn(tester);
    expect(courses.asked, 1);

    courses.current!['course_progress'] = {
      'assignments_completed': 2,
      'total_assignments_count': 37,
    };
    await pullDown(tester);

    expect(courses.asked, 2);
    expect(find.text('2 of 37 assignments completed'), findsOneWidget);
  }, variant: bothPhones);

  /// Leaves the app for another one, and opens it again.
  void leaveAndComeBack(WidgetTester tester) => [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ].forEach(tester.binding.handleAppLifecycleStateChanged);

  testWidgets('and once more if the app was still asking', (tester) async {
    await openLearn(tester);
    courses.holds = Completer();
    await openApp(tester, 'staging');
    await waitUntil(tester, () => courses.asked == 2);

    leaveAndComeBack(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(courses.asked, 2);

    // The internet from before is gone.
    courses.trouble = 500;
    courses.holds!.complete();
    await waitUntil(tester, () => courses.asked == 3);
    await letRequestsFinish(tester);
    expect(courses.asked, 3);
  });

  testWidgets('coming back to the app asks for the newest courses', (
    tester,
  ) async {
    await openLearn(tester);
    courses.current!['course_progress'] = {
      'assignments_completed': 2,
      'total_assignments_count': 37,
    };

    leaveAndComeBack(tester);
    await letRequestsFinish(tester);

    expect(courses.asked, 2);
    expect(find.text('2 of 37 assignments completed'), findsOneWidget);
  });

  testWidgets('courses show even if they come once the sign-in page is gone', (
    tester,
  ) async {
    courses.holds = Completer();
    useTallScreen(tester);
    await openSignInScreen(tester);
    await signIn(tester);
    // The app asks while the page still slides away.
    await waitUntil(tester, () => courses.asked == 1);
    expect(find.byType(TextBox), findsWidgets);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.byType(TextBox), findsNothing);

    courses.holds!.complete();
    await waitFor(tester, 'Resume Course');
    await letRequestsFinish(tester);
  });

  testWidgets('a wide picture fills its place in the row', (tester) async {
    courses.picture = widePicture;
    await openLearn(tester);
    final place = find.descendant(
      of: find.byType(CourseCard).first,
      matching: find.byType(CoursePicture),
    );
    expect(
      tester.getRect(
        find.descendant(of: place, matching: find.byType(RawImage)),
      ),
      tester.getRect(place),
    );
  });

  for (final width in [320.0, 390.0, 430.0]) {
    testWidgets('on a screen $width wide, the row shows that it goes on', (
      tester,
    ) async {
      await openLearn(tester);
      tester.view.physicalSize = Size(width, 1200) * 3;
      await tester.pumpAndSettle();

      final cards = find.byType(CourseCard);
      expect(cards, findsNWidgets(3));
      expect(
        [for (var i = 0; i < 3; i++) tester.getRect(cards.at(i))],
        contains(
          isA<Rect>()
              .having((card) => card.left, 'left', lessThan(width - 24))
              .having((card) => card.right, 'right', greaterThan(width + 24)),
        ),
      );
    });
  }

  testWidgets('nothing moves for someone who asked for that', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(reduceMotion: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    courses.holds = Completer();
    await arrive(tester);
    expect(find.bySemanticsLabel('Please wait'), findsOneWidget);
    // Would never settle otherwise.
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 5),
    );

    courses.holds!.complete();
    await waitFor(tester, 'Resume Course');
    await letRequestsFinish(tester);
  });

  testWidgets('the row of other courses stays where the learner moved it', (
    tester,
  ) async {
    await openLearn(tester);
    await tester.drag(
      find.text('The Way of Bodhisattva'),
      const Offset(-150, 0),
    );
    await tester.pumpAndSettle();
    final place = tester.getTopLeft(find.text('The Way of Bodhisattva'));

    await pullDown(tester);

    expect(courses.asked, 2);
    expect(tester.getTopLeft(find.text('The Way of Bodhisattva')), place);
  });

  testWidgets('a learner without courses is told so, and can look again', (
    tester,
  ) async {
    final joined = courses.current;
    courses
      ..current = null
      ..others.clear();
    await openLearn(tester);

    expect(find.text('No Courses'), findsOneWidget);
    expect(
      find.text('You are not enrolled in any courses yet.'),
      findsOneWidget,
    );

    courses.current = joined;
    await pullDown(tester);
    expect(find.text('Resume Course'), findsOneWidget);
    expect(find.text('No Courses'), findsNothing);
  });

  testWidgets('the app says that it is still looking for the courses', (
    tester,
  ) async {
    courses.holds = Completer();
    await arrive(tester);

    expect(find.bySemanticsLabel('Please wait'), findsOneWidget);
    expect(find.text('No Courses'), findsNothing);

    courses.holds!.complete();
    await waitFor(tester, 'Resume Course');
    await letRequestsFinish(tester);
    expect(find.bySemanticsLabel('Please wait'), findsNothing);
  });

  const offline = 'Slow or no internet connection';
  const failed = 'Something went wrong';

  testWidgets('a learner can try again if no answer comes', (tester) async {
    courses.holds = Completer();
    await arrive(tester);
    await waitUntil(tester, () => courses.asked == 1);
    // The server can need this long for a very large course.
    await tester.pump(const Duration(seconds: 50));
    await tester.pump();
    expect(find.text(offline), findsNothing);
    // The app's own time limit.
    await tester.pump(const Duration(seconds: 10));
    await waitFor(tester, offline);
    await tester.pumpAndSettle();
    expect(find.text('No Courses'), findsNothing);

    courses.holds = null;
    await tester.tap(find.text('Try Again'));
    await waitFor(tester, 'Resume Course');
    await letRequestsFinish(tester);
    expect(find.text(offline), findsNothing);
  });

  group('an answer that comes slowly', () {
    /// Lets the first half come after 50 seconds, and waits for as long again.
    Future<void> receiveHalf(WidgetTester tester) async {
      final starts = courses.holds = Completer();
      courses.holdsRest = Completer();
      await arrive(tester);
      await waitUntil(tester, () => courses.asked == 1);
      await tester.pump(const Duration(seconds: 50));
      starts.complete();
      await waitUntil(tester, () => courses.isHalfSent);
      await letRequestsFinish(tester);
      await tester.pump(const Duration(seconds: 50));
      await tester.pump();
      expect(find.text(offline), findsNothing);
    }

    testWidgets('is worth the wait', (tester) async {
      await receiveHalf(tester);
      courses.holdsRest!.complete();
      await waitFor(tester, 'Resume Course');
      await letRequestsFinish(tester);
      expect(find.text(offline), findsNothing);
    });

    testWidgets('can also stop halfway', (tester) async {
      await receiveHalf(tester);
      await tester.pump(const Duration(seconds: 10));
      await waitFor(tester, offline);
      await tester.pumpAndSettle();
      expect(find.text('Try Again'), findsOneWidget);
    });
  });

  testWidgets('a learner can try again after a mistake on the server', (
    tester,
  ) async {
    courses.trouble = 500;
    await openLearn(tester);
    expect(find.text(failed), findsOneWidget);
    expect(find.text('No Courses'), findsNothing);

    courses
      ..trouble = null
      ..holds = Completer();
    await tester.tap(find.text('Try Again'));
    await tester.pump();
    // The app says that it is trying.
    expect(find.text(failed), findsOneWidget);
    expect(find.text('Try Again'), findsNothing);
    expect(find.bySemanticsLabel('Please wait'), findsOneWidget);

    courses.holds!.complete();
    await waitFor(tester, 'Resume Course');
    await letRequestsFinish(tester);
    expect(find.text(failed), findsNothing);
  });

  testWidgets('trouble while refreshing hides no courses', (tester) async {
    await openLearn(tester);

    lms.online = false;
    await pullDown(tester);
    expect(find.text(offline), findsOneWidget);
    expect(find.text('Resume Course'), findsOneWidget);

    lms.online = true;
    courses.trouble = 500;
    await pullDown(tester);
    expect(find.text(failed), findsOneWidget);
    expect(find.text(offline), findsNothing);
    expect(find.text('Resume Course'), findsOneWidget);

    courses.trouble = null;
    await tester.tap(find.text('Try Again'));
    await letRequestsFinish(tester);
    await tester.pumpAndSettle();
    expect(find.text(failed), findsNothing);
    expect(find.text('Resume Course'), findsOneWidget);
  });

  group('opening a course', () {
    /// Goes to the page of the course and back.
    Future<void> expectOpens(
      WidgetTester tester,
      Finder button,
      String course,
    ) async {
      await tester.ensureVisible(button);
      await tapAndWait(tester, button);
      expect(home.hitTestable(), findsNothing);
      expect(find.text(course).hitTestable(), findsOneWidget);
      await tester.tap(find.byType(GoBack));
      await tester.pumpAndSettle();
      expect(home.hitTestable(), findsOneWidget);
    }

    testWidgets('from its card or its button', (tester) async {
      await openLearn(tester);

      await expectOpens(tester, find.text(currentCourse), currentCourse);
      await expectOpens(tester, find.text('Resume Course'), currentCourse);
      await expectOpens(
        tester,
        find.text('The Way of Bodhisattva'),
        'The Way of Bodhisattva',
      );
    });
  });
}
