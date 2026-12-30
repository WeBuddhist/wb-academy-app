import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wb_academy/core/parts/app_icon.dart';
import 'package:wb_academy/core/parts/buttons.dart';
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

  /// Signs in, and arrives on the Learn tab.
  Future<void> openLearn(WidgetTester tester) async {
    useTallScreen(tester);
    await openSignInScreen(tester);
    await signIn(tester);
    await waitForLearn(tester);
  }

  /// Presses the link on the Learn tab. The server may hold back its answer.
  Future<void> pressLink(WidgetTester tester) async {
    await tester.tap(find.textContaining('View All Courses'));
    // The page slides in.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  /// Waits until the app has nothing left to ask.
  Future<void> finish(WidgetTester tester) async {
    await letRequestsFinish(tester);
    await tester.pumpAndSettle();
  }

  Future<void> openAllCourses(WidgetTester tester) async {
    await openLearn(tester);
    await goToAllCourses(tester);
  }

  Future<void> choose(WidgetTester tester, String filter) async {
    // The filters move sideways.
    await tester.ensureVisible(find.text(filter));
    await tester.tap(find.text(filter));
    await tester.pumpAndSettle();
  }

  /// The names of the courses on the page, in order. A name is the first text on
  /// its card.
  List<String> shown(WidgetTester tester) => [
    for (final card in find.byType(CourseCard).evaluate())
      tester
          .widget<Text>(
            find
                .descendant(
                  of: find.byElementPredicate((it) => it == card),
                  matching: find.byType(Text),
                )
                .first,
          )
          .data!,
  ];

  /// What is on the card of [course] besides its name.
  Finder onCard(String course, Finder what) => find.descendant(
    of: find.ancestor(of: find.text(course), matching: find.byType(CourseCard)),
    matching: what,
  );

  /// One course of each kind: going on, over, over with a certificate, and still
  /// to begin.
  void joinOneOfEach() => courses
    ..current = FakeCourses.joined('Going on', progress: (3, 8))
    ..others = [
      FakeCourses.toBegin('To begin'),
      FakeCourses.joined('Over', end: '2024-03-05T12:00:00Z'),
      FakeCourses.joined(
        'Certified',
        end: '2024-03-05T12:00:00Z',
        hasCertificate: true,
      ),
    ];

  /// More courses than the server gives at once.
  void joinSixtyOne() => courses.others = [
    for (var i = 1; i <= 60; i++) FakeCourses.joined('Course $i'),
  ];

  /// The server's second page of courses, without how far the learner is.
  bool isSecondPage(Map<String, String> asks) =>
      asks['page'] == '2' && !asks.containsKey('requested_fields');

  group('the link on the Learn tab', () {
    testWidgets('counts all the courses, and leads to them', (tester) async {
      courses.others = [
        for (var i = 1; i <= 9; i++) FakeCourses.joined('Course $i'),
      ];
      await openLearn(tester);
      expect(find.text('View All Courses (10)'), findsOneWidget);

      await pressLink(tester);
      await finish(tester);
      expect(find.text('All Courses'), findsOneWidget);
      expect(shown(tester), [
        for (var i = 1; i <= 9; i++) 'Course $i',
        currentCourse,
      ]);

      await tester.tap(find.byType(GoBack));
      await finish(tester);
      expect(home.hitTestable(), findsOneWidget);
    }, variant: bothPhones);

    testWidgets('counts a course that the page was the first to find', (
      tester,
    ) async {
      await openLearn(tester);
      courses.others.insert(0, FakeCourses.joined('Just joined'));
      await goToAllCourses(tester);
      expect(shown(tester), hasLength(5));

      await tester.tap(find.byType(GoBack));
      await finish(tester);
      expect(find.text('View All Courses (5)'), findsOneWidget);
      expect(find.text('Just joined'), findsOneWidget);
    });

    testWidgets('is not there if the learner has only one course', (
      tester,
    ) async {
      courses.others.clear();
      await openLearn(tester);

      expect(find.text(currentCourse), findsOneWidget);
      expect(find.textContaining('View All Courses'), findsNothing);
    });
  });

  group('the filters', () {
    testWidgets('show the courses that are going on, completed or over', (
      tester,
    ) async {
      joinOneOfEach();
      await openAllCourses(tester);
      expect(shown(tester), ['To begin', 'Over', 'Certified', 'Going on']);

      await choose(tester, 'In Progress');
      expect(shown(tester), ['Going on']);
      await choose(tester, 'Completed');
      expect(shown(tester), ['Certified']);
      await choose(tester, 'Ended');
      expect(shown(tester), ['Over']);
      await choose(tester, 'All');
      expect(shown(tester), hasLength(4));
      // The phone knows them all, so it doesn't ask again.
      expect(courses.askedAll, hasLength(2));
    }, variant: bothPhones);

    testWidgets('a certificate counts even if the course goes on', (
      tester,
    ) async {
      courses
        ..current = FakeCourses.joined('Going on')
        ..others = [FakeCourses.joined('Certified', hasCertificate: true)];
      await openAllCourses(tester);

      await choose(tester, 'Completed');
      expect(shown(tester), ['Certified']);
      await choose(tester, 'In Progress');
      expect(shown(tester), ['Going on']);
    });

    testWidgets('a course goes on if staff gave it no end', (tester) async {
      courses.others = [
        FakeCourses.joined('Ends later', end: '2099-03-05T12:00:00Z'),
        FakeCourses.joined('Without a start', start: null),
      ];
      await openAllCourses(tester);

      await choose(tester, 'In Progress');
      expect(shown(tester), ['Ends later', currentCourse]);
    });

    for (final (filter, message) in [
      ('In Progress', 'No Courses in Progress'),
      ('Completed', 'No Completed Courses'),
      ('Ended', 'No Courses'),
    ]) {
      testWidgets('"$filter" says so if it has none', (tester) async {
        courses
          ..current = null
          ..others = [
            for (final name in ['To begin', 'Later']) FakeCourses.toBegin(name),
          ];
        await openAllCourses(tester);
        await choose(tester, filter);

        expect(shown(tester), isEmpty);
        expect(find.text(message), findsOneWidget);
      });
    }
  });

  testWidgets('each course says when it starts or ends', (tester) async {
    joinOneOfEach();
    await openAllCourses(tester);

    for (final (course, date) in [
      ('To begin', 'Course Starts Mar 5, 2099'),
      ('Over', 'Course Ended Mar 5, 2024'),
      ('Certified', 'Course Ended Mar 5, 2024'),
      ('Going on', 'Course Starts Sep 26, 2023'),
    ]) {
      expect(onCard(course, find.text(date)), findsOneWidget);
    }
  });

  testWidgets('courses come first, and how far the learner is after them', (
    tester,
  ) async {
    joinOneOfEach();
    courses
      ..others.add(FakeCourses.joined('Begun', progress: (1, 8)))
      ..holdsProgress = Completer();
    await openLearn(tester);
    await pressLink(tester);
    await waitFor(tester, 'Over');
    final bar = onCard('Begun', find.byType(LinearProgressIndicator));
    expect(bar, findsNothing);
    final place = tester.getRect(find.text('Begun'));
    // The Learn tab knows it of the current course.
    final current = onCard('Going on', find.byType(LinearProgressIndicator));
    expect(tester.widget<LinearProgressIndicator>(current).value, 3 / 8);

    courses.holdsProgress!.complete();
    await waitUntil(tester, () => bar.evaluate().isNotEmpty);
    await tester.pumpAndSettle();
    expect(tester.widget<LinearProgressIndicator>(bar).value, 1 / 8);
    // Nothing jumps away under a finger.
    expect(tester.getRect(find.text('Begun')), place);
    // The others have no assignments.
    expect(find.byType(LinearProgressIndicator), findsNWidgets(2));
  });

  testWidgets('what the app knew before stays until it knows better', (
    tester,
  ) async {
    joinOneOfEach();
    await openAllCourses(tester);
    await tester.tap(find.byType(GoBack));
    await tester.pumpAndSettle();
    courses
      ..current = FakeCourses.joined('Going on', progress: (4, 8))
      ..holdsProgress = Completer();
    double? part() => tester
        .widget<LinearProgressIndicator>(
          onCard('Going on', find.byType(LinearProgressIndicator)),
        )
        .value;

    // The newest courses are here, but not yet how far the learner is.
    await pressLink(tester);
    await waitUntil(tester, () => courses.askedAll.length == 4);
    expect(part(), 3 / 8);

    courses.holdsProgress!.complete();
    await finish(tester);
    expect(part(), 4 / 8);
  });

  testWidgets('no course is missing if the learner has very many', (
    tester,
  ) async {
    courses.others = [
      for (var i = 1; i <= 60; i++)
        FakeCourses.joined('Course $i', progress: (i, 60)),
    ];
    await openAllCourses(tester);
    // Each page once for the courses, and then some at a time for how far the
    // learner is.
    expect(
      [
        for (final asked in courses.askedAll)
          (asked['page'], asked.containsKey('requested_fields')),
      ],
      [
        ('1', false),
        ('2', false),
        for (var page = 1; page <= 7; page++) ('$page', true),
      ],
    );

    await tester.scrollUntilVisible(
      find.text(currentCourse),
      800,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    final last = onCard('Course 60', find.byType(LinearProgressIndicator));
    expect(tester.widget<LinearProgressIndicator>(last).value, 1);
  });

  testWidgets('leaving the page stops the app from asking for more', (
    tester,
  ) async {
    joinSixtyOne();
    courses.holdsProgress = Completer();
    await openLearn(tester);
    await pressLink(tester);
    await waitUntil(tester, () => courses.askedAll.length == 3);

    await tester.tap(find.byType(GoBack));
    await tester.pumpAndSettle();
    courses.holdsProgress!.complete();
    await letRequestsFinish(tester);
    expect(courses.askedAll, hasLength(3));
  });

  group('without internet', () {
    const offline = 'Slow or no internet connection';

    testWidgets('the page shows the courses from before, and filters them', (
      tester,
    ) async {
      joinOneOfEach();
      await openAllCourses(tester);

      lms.online = false;
      await openApp(tester, 'staging');
      await waitForLearn(tester);
      await pressLink(tester);
      await waitFor(tester, offline);
      await tester.pumpAndSettle();
      expect(shown(tester), hasLength(4));
      expect(
        onCard('Going on', find.byType(LinearProgressIndicator)),
        findsOneWidget,
      );
      await choose(tester, 'Ended');
      expect(shown(tester), ['Over']);
    });

    testWidgets(
      'a learner who sees the page for the first time gets the courses '
      'that the Learn tab knows',
      (tester) async {
        courses
          ..current = FakeCourses.joined(
            'Going on',
            progress: (3, 8),
            since: '2026-11-01T00:00:00Z',
          )
          ..others = [
            FakeCourses.joined('Newest', since: '2026-12-01T00:00:00Z'),
            FakeCourses.joined(
              'Oldest',
              hasCertificate: true,
              since: '2026-10-01T00:00:00Z',
            ),
          ];
        await openLearn(tester);
        lms.online = false;
        await pressLink(tester);
        await waitFor(tester, offline);
        await tester.pumpAndSettle();

        // In the order of the server.
        expect(shown(tester), ['Newest', 'Going on', 'Oldest']);
        expect(
          onCard('Going on', find.byType(LinearProgressIndicator)),
          findsOneWidget,
        );
        expect(find.textContaining("couldn't be loaded"), findsNothing);
        await choose(tester, 'Completed');
        expect(shown(tester), ['Oldest']);
      },
    );

    testWidgets('the page says how many courses it does not know', (
      tester,
    ) async {
      courses.others = [
        for (var i = 1; i <= 9; i++) FakeCourses.joined('Course $i'),
      ];
      await openLearn(tester);
      lms.online = false;
      await pressLink(tester);
      await waitFor(tester, offline);
      await tester.pumpAndSettle();
      expect(shown(tester), hasLength(7));
      const missing = "3 of your courses couldn't be loaded.";
      expect(find.text(missing), findsOneWidget);
      // One of those can be completed.
      await choose(tester, 'Completed');
      expect(find.text('No Completed Courses'), findsNothing);
      expect(find.text(missing), findsOneWidget);

      lms.online = true;
      await tester.tap(find.text('Try Again'));
      await finish(tester);
      expect(find.text('No Completed Courses'), findsOneWidget);
      expect(find.text(missing), findsNothing);
      await choose(tester, 'All');
      expect(shown(tester), hasLength(10));
      expect(find.text(offline), findsNothing);
    });
  });

  group('if the server gives only a part', () {
    const problem = 'Something went wrong';
    const missing = "11 of your courses couldn't be loaded.";

    testWidgets('the page shows it, and says how many are missing', (
      tester,
    ) async {
      joinSixtyOne();
      courses.troubleWith = isSecondPage;
      await openLearn(tester);
      await pressLink(tester);
      await waitFor(tester, problem);
      await tester.pumpAndSettle();
      expect(shown(tester).first, 'Course 1');
      expect(find.text(missing), findsOneWidget);

      // The app remembers that it isn't all.
      lms.online = false;
      await openApp(tester, 'staging');
      await waitForLearn(tester);
      await pressLink(tester);
      await waitFor(tester, 'Slow or no internet connection');
      await tester.pumpAndSettle();
      expect(shown(tester).first, 'Course 1');
      expect(find.text(missing), findsOneWidget);
    });

    testWidgets('all the courses from before stay', (tester) async {
      joinSixtyOne();
      await openAllCourses(tester);
      await tester.tap(find.byType(GoBack));
      await finish(tester);
      courses
        ..others.insert(0, FakeCourses.joined('Just joined'))
        ..troubleWith = isSecondPage;

      await pressLink(tester);
      await waitFor(tester, problem);
      await tester.pumpAndSettle();
      expect(shown(tester).first, 'Course 1');
      expect(find.textContaining("couldn't be loaded"), findsNothing);

      // The phone now has the new first part and the old second one. The course
      // that moved from one to the other is in neither.
      lms.online = false;
      await openApp(tester, 'staging');
      await waitForLearn(tester);
      await pressLink(tester);
      await waitFor(tester, 'Slow or no internet connection');
      await tester.pumpAndSettle();
      expect(shown(tester).first, 'Just joined');
      expect(
        find.text("1 of your courses couldn't be loaded."),
        findsOneWidget,
      );
    });

    testWidgets('the courses stay without how far the learner is', (
      tester,
    ) async {
      joinOneOfEach();
      courses.troubleWith = (asks) => asks.containsKey('requested_fields');
      await openLearn(tester);
      await pressLink(tester);
      await waitFor(tester, problem);
      await tester.pumpAndSettle();
      expect(shown(tester), hasLength(4));
      expect(find.textContaining("couldn't be loaded"), findsNothing);
    });
  });

  testWidgets('the app says that it is still looking', (tester) async {
    courses.others = [
      for (var i = 1; i <= 9; i++) FakeCourses.joined('Course $i'),
    ];
    await openLearn(tester);
    courses.holds = Completer();
    await pressLink(tester);
    await waitFor(tester, 'Course 1');
    expect(find.bySemanticsLabel('Please wait'), findsNothing);
    // The filters move sideways, and an outline never settles.
    await tester.ensureVisible(find.text('Completed'));
    await tester.pump();
    await tester.tap(find.text('Completed'));
    await tester.pump();
    // One that the Learn tab doesn't know could be completed.
    expect(find.bySemanticsLabel('Please wait'), findsOneWidget);
    expect(find.text('No Completed Courses'), findsNothing);

    courses.holds!.complete();
    await finish(tester);
    expect(find.bySemanticsLabel('Please wait'), findsNothing);
    expect(find.text('No Completed Courses'), findsOneWidget);
  });

  testWidgets('pulling down asks for the newest courses', (tester) async {
    joinOneOfEach();
    await openAllCourses(tester);
    courses.others.insert(0, FakeCourses.joined('Just joined'));

    await tester.fling(find.text('Over'), const Offset(0, 400), 1000);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await finish(tester);
    expect(shown(tester).first, 'Just joined');
  }, variant: bothPhones);

  testWidgets(
    'pulling down works while the app finds out how far the learner is',
    (tester) async {
      joinOneOfEach();
      final progress = courses.holdsProgress = Completer();
      await openLearn(tester);
      await pressLink(tester);
      await waitUntil(tester, () => courses.askedAll.length == 2);
      courses.others.insert(0, FakeCourses.joined('Just joined'));

      await tester.fling(find.text('Over'), const Offset(0, 400), 1000);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      await waitFor(tester, 'Just joined');
      // The newest courses are here, so the page is no longer pulled down.
      await tester.pumpAndSettle();
      expect(find.byType(RefreshProgressIndicator), findsNothing);
      expect(find.byType(CupertinoActivityIndicator), findsNothing);

      // What comes of the first time doesn't take the place of the second.
      progress.complete();
      await finish(tester);
      expect(shown(tester).first, 'Just joined');
      expect(
        onCard('Going on', find.byType(LinearProgressIndicator)),
        findsOneWidget,
      );
    },
    variant: bothPhones,
  );

  group('a course that cannot be opened', () {
    const notStarted = "This course hasn't started yet.";
    const noAccess = "You don't currently have access to this course.";

    testWidgets('has a lock, and its page says why', (tester) async {
      courses.others = [
        FakeCourses.toBegin('To begin'),
        FakeCourses.joined('Over for them', refused: 'audit_expired'),
        FakeCourses.joined('Closed', refused: 'not_visible_to_user'),
        FakeCourses.joined('Open'),
      ];
      await openAllCourses(tester);

      for (final (course, why) in [
        ('To begin', notStarted),
        ('Over for them', FakeCourses.accessExpired),
        ('Closed', noAccess),
        ('Open', null),
      ]) {
        expect(
          onCard(course, findAppIcon(AppIcon.locked)),
          why == null ? findsNothing : findsOneWidget,
        );
        await tapAndWait(tester, find.text(course));
        for (final reason in [
          notStarted,
          FakeCourses.accessExpired,
          noAccess,
        ]) {
          expect(
            find.text(reason),
            reason == why ? findsOneWidget : findsNothing,
          );
        }
        if (course == 'To begin') {
          expect(find.text('Course Starts Mar 5, 2099'), findsOneWidget);
        }
        await tester.tap(find.byType(GoBack));
        await tester.pumpAndSettle();
      }
    }, variant: bothPhones);

    testWidgets('can be once it starts, whatever the server said before', (
      tester,
    ) async {
      final yesterday = DateTime.now().toUtc().subtract(
        const Duration(days: 1),
      );
      courses.others = [
        FakeCourses.joined(
          'Began',
          start: yesterday.toIso8601String(),
          refused: 'course_not_started',
        ),
      ];
      await openAllCourses(tester);
      await choose(tester, 'In Progress');

      expect(shown(tester), ['Began', currentCourse]);
      expect(findAppIcon(AppIcon.locked), findsNothing);
      await tapAndWait(tester, find.text('Began'));
      expect(find.text(notStarted), findsNothing);
      expect(find.text('Resume Course'), findsOneWidget);
    });

    testWidgets('has its lock on the Learn tab too', (tester) async {
      courses.others = [
        FakeCourses.joined('Closed', refused: 'audit_expired'),
        FakeCourses.joined('Open'),
      ];
      await openLearn(tester);

      final lock = findAppIcon(AppIcon.locked);
      expect(onCard('Closed', lock), findsOneWidget);
      expect(onCard('Open', lock), findsNothing);
    });

    testWidgets('cannot be started from the Learn tab', (tester) async {
      courses.current = FakeCourses.toBegin('To begin');
      await openLearn(tester);

      expect(find.text(notStarted), findsOneWidget);
      expect(find.text('Course Starts Mar 5, 2099'), findsOneWidget);
      expect(find.text('Start Course'), findsNothing);
    });
  });
}
