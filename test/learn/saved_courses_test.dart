import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/sign_in_steps.dart';
import '../fake_accounts.dart';
import '../fake_courses.dart';
import '../fake_lms.dart';
import '../open_app.dart';
import '../wait_for.dart';

const _offline = 'Slow or no internet connection';

void main() {
  late Directory files;
  late FakeLms lms;
  late FakeCourses courses;

  setUp(() async {
    files = useNewPhone();
    lms = await FakeLms.start();
    final accounts = FakeAccounts();
    lms.answer = accounts.answer;
    courses = accounts.courses;
  });

  Future<void> finish(WidgetTester tester) async {
    await letRequestsFinish(tester);
    await tester.pumpAndSettle();
  }

  Future<void> openSignedIn(WidgetTester tester) async {
    useTallScreen(tester);
    await openSignInScreen(tester);
    await signIn(tester);
    await waitUntil(tester, () => home.evaluate().isNotEmpty);
    await finish(tester);
    expect(find.text(currentCourse), findsOneWidget);
  }

  Future<void> logOut(WidgetTester tester) async {
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log out').last);
    await waitUntil(tester, () => home.evaluate().isEmpty);
    await finish(tester);
  }

  /// Whether anything on the phone still mentions the learner's course.
  bool phoneKnowsCourse() => [
    for (final file in files.listSync(recursive: true))
      if (file is File) file.readAsBytesSync(),
  ].any((bytes) => latin1.decode(bytes).contains('course-v1:Demo'));

  /// How many pictures are on the phone.
  int pictures() => files
      .listSync(recursive: true)
      .where((file) => file is File && file.path.contains('/pictures/'))
      .length;

  testWidgets('a learner sees their courses without internet', (tester) async {
    await openSignedIn(tester);
    final asked = {...courses.picturesAsked};
    expect(asked, hasLength(4));

    lms.online = false;
    imageCache.clear();
    await openApp(tester, 'staging');
    await finish(tester);

    expect(find.text(currentCourse), findsOneWidget);
    expect(find.text('1 of 37 assignments completed'), findsOneWidget);
    expect(find.text('The Way of Bodhisattva'), findsOneWidget);
    expect(find.text(_offline), findsOneWidget);
    // Their pictures too.
    expect(
      find.byType(RawImage).evaluate().map((picture) {
        return (picture.widget as RawImage).image?.width;
      }),
      everyElement(isNotNull),
    );
    expect(courses.picturesAsked.toSet(), asked);
  });

  testWidgets('saved courses show while the newest are on their way', (
    tester,
  ) async {
    await openSignedIn(tester);

    courses
      ..holds = Completer()
      ..current!['course_progress'] = {
        'assignments_completed': 2,
        'total_assignments_count': 37,
      };
    await openApp(tester, 'staging');
    await waitFor(tester, '1 of 37 assignments completed');
    expect(find.text(_offline), findsNothing);

    courses.holds!.complete();
    await waitFor(tester, '2 of 37 assignments completed');
    await finish(tester);
    expect(find.text(currentCourse), findsOneWidget);
  });

  testWidgets('a picture on the phone is not downloaded again', (tester) async {
    await openSignedIn(tester);
    final asked = courses.picturesAsked.length;

    imageCache.clear();
    await openApp(tester, 'staging');
    await finish(tester);

    expect(find.text(currentCourse), findsOneWidget);
    expect(courses.picturesAsked, hasLength(asked));
  });

  testWidgets('logging out leaves nothing of the learner on the phone', (
    tester,
  ) async {
    await openSignedIn(tester);
    expect(phoneKnowsCourse(), isTrue);
    expect(pictures(), 4);

    await logOut(tester);

    expect(phoneKnowsCourse(), isFalse);
    expect(pictures(), 0);
  });

  testWidgets('nor does an answer that comes after logging out', (
    tester,
  ) async {
    await openSignedIn(tester);
    courses.holds = Completer();
    await openApp(tester, 'staging');
    await waitFor(tester, currentCourse);
    // The next request has reached the server.
    await waitUntil(tester, () => courses.asked == 2);

    await logOut(tester);
    courses.holds!.complete();
    await finish(tester);

    expect(phoneKnowsCourse(), isFalse);
  });

  testWidgets('nor does a picture that comes after logging out', (
    tester,
  ) async {
    courses.holdsPictures = Completer();
    await openSignedIn(tester);
    await waitUntil(tester, () => courses.picturesAsked.length == 4);

    await logOut(tester);
    courses.holdsPictures!.complete();
    await finish(tester);

    expect(pictures(), 0);
  });

  testWidgets('after signing in again, courses are saved again', (
    tester,
  ) async {
    await openSignedIn(tester);
    await logOut(tester);
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    await signIn(tester);
    await waitUntil(tester, () => home.evaluate().isNotEmpty);
    await finish(tester);

    expect(phoneKnowsCourse(), isTrue);
    expect(pictures(), 4);
  });

  testWidgets('the next learner never sees the courses of the one before', (
    tester,
  ) async {
    await openSignedIn(tester);
    // As when the phone's secure storage loses the sign-in.
    File('${files.path}/support/signed_in').deleteSync();

    courses.holds = Completer();
    final before = courses.asked;
    await openSignInScreen(tester);
    await signIn(tester);
    // The app looks for courses on the phone before it asks.
    await waitUntil(tester, () => courses.asked > before);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(currentCourse), findsNothing);

    courses.holds!.complete();
    await finish(tester);
  });

  testWidgets('a damaged file only means no saved courses', (tester) async {
    await openSignedIn(tester);
    for (final file in files.listSync(recursive: true)) {
      if (file is File && file.path.contains('.sqlite')) {
        file.writeAsStringSync('This is no database at all. ' * 1000);
      }
    }

    await openApp(tester, 'staging');
    await finish(tester);
    expect(find.text(currentCourse), findsOneWidget);

    // Logging out clears it away, and the app begins a new one.
    await logOut(tester);
    await openSignInScreen(tester);
    await signIn(tester);
    await waitUntil(tester, () => home.evaluate().isNotEmpty);
    await finish(tester);
    lms.online = false;
    await openApp(tester, 'staging');
    await finish(tester);
    expect(find.text(currentCourse), findsOneWidget);
  });
}
