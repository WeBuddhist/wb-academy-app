import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import '../both_phones.dart';
import '../fake_accounts.dart';
import '../fake_lms.dart';
import '../open_app.dart';
import '../wait_for.dart';
import 'sign_in_steps.dart';

void main() {
  late Directory files;
  late FakeLms lms;
  late FakeAccounts accounts;

  setUp(() async {
    files = useNewPhone();
    lms = await FakeLms.start();
    accounts = FakeAccounts();
    lms.answer = accounts.answer;
  });

  const ended = 'Your sign-in has ended. Please sign in again.';

  /// How often the app may ask for tokens when it is opened with an expired one:
  /// for the sign-in before, and at most once for each of its two requests.
  final oneRenewalPerRequest = inInclusiveRange(2, 3);

  Future<void> openSignedIn(WidgetTester tester) async {
    await openSignInScreen(tester);
    await signIn(tester);
    await waitForHome(tester);
  }

  Future<void> reopen(WidgetTester tester) => openApp(tester, 'staging');

  testWidgets('a learner stays signed in after closing the app', (
    tester,
  ) async {
    await openSignedIn(tester);
    await reopen(tester);

    await waitForHome(tester);
    expect(accounts.tokenRequests, hasLength(1));
    expect(accounts.visits, 2);
  });

  testWidgets('a learner without internet is still signed in', (tester) async {
    await openSignedIn(tester);
    lms.online = false;
    await reopen(tester);

    await waitForHome(tester);
  });

  testWidgets('an expired sign-in is renewed unnoticed, again and again', (
    tester,
  ) async {
    await openSignedIn(tester);
    for (var visit = 2; visit <= 3; visit++) {
      accounts.expireToken();
      await reopen(tester);
      await waitForHome(tester);
      expect(accounts.visits, visit);
      expect(accounts.courses.asked, visit);
    }
    expect(accounts.tokenRequests, hasLength(3));
  });

  testWidgets('a sign-in that has really ended leads back to sign-in', (
    tester,
  ) async {
    await openSignedIn(tester);
    accounts
      ..expireToken()
      ..forgetsLearner = true;
    await reopen(tester);

    await waitFor(tester, ended);
    await tester.pumpAndSettle();
    expect(home, findsNothing);

    await reopen(tester);
    await waitFor(tester, 'Server connected');
    expect(home, findsNothing);
    expect(find.text(ended), findsNothing);
  });

  testWidgets('a learner whose sign-in ended can sign in again', (
    tester,
  ) async {
    await openSignedIn(tester);
    accounts
      ..expireToken()
      ..forgetsLearner = true;
    await reopen(tester);
    await waitFor(tester, ended);
    await tester.pumpAndSettle();

    await signIn(tester);

    await waitForHome(tester);
  });

  for (final (status, body) in [
    (500, '<h1>500</h1>'),
    (429, '<h1>429</h1>'),
    (401, '{"error": "invalid_client"}'),
    (200, '<h1>Welcome to the hotel Wi-Fi</h1>'),
  ]) {
    testWidgets('trouble while renewing ($status $body) signs nobody out', (
      tester,
    ) async {
      await openSignedIn(tester);
      accounts
        ..expireToken()
        ..tokenAnswer = (status: status, body: body);
      await reopen(tester);
      await waitForHome(tester);
      expect(accounts.tokenRequests.length, oneRenewalPerRequest);
      expect(find.text(tashi), findsOneWidget);

      accounts.tokenAnswer = null;
      await reopen(tester);
      await waitForHome(tester);
      expect(accounts.visits, 2);
    });
  }

  testWidgets('"not signed in" after a renewal only means "not allowed"', (
    tester,
  ) async {
    await openSignedIn(tester);
    accounts.allowsLearner = false;
    await reopen(tester);
    await waitForHome(tester);
    expect(accounts.tokenRequests.length, oneRenewalPerRequest);
  });

  testWidgets('installing the app again starts signed out', (tester) async {
    await openSignedIn(tester);
    // An iPhone deletes the app's files, but keeps its secure storage.
    for (final file in files.listSync()) {
      file.deleteSync(recursive: true);
    }
    await reopen(tester);
    await waitFor(tester, 'Server connected');
    expect(home, findsNothing);
  });

  testWidgets('broken secure storage only means signing in each time', (
    tester,
  ) async {
    FlutterSecureStoragePlatform.instance = _BrokenStorage();
    await openSignedIn(tester);
    await reopen(tester);
    await waitFor(tester, 'Server connected');
    expect(home, findsNothing);
  });

  /// Asks to log out, which the app then asks about.
  Future<void> askToLogOut(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Log out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
  }

  Future<void> logOut(WidgetTester tester) async {
    await askToLogOut(tester);
    expect(find.text('Are you sure you want to log out?'), findsOneWidget);
    await tester.tap(find.text('Log out').last);
    await tester.pump();
  }

  testWidgets('a learner logs out for good', (tester) async {
    await openSignedIn(tester);
    await logOut(tester);
    await waitFor(tester, 'Server connected');
    await tester.pumpAndSettle();
    expect(home, findsNothing);
    expect(find.text(ended), findsNothing);
    await letRequestsFinish(tester);
    expect(accounts.revoked, ['refresh-1']);
    expect(await const FlutterSecureStorage().readAll(), isEmpty);

    await reopen(tester);
    await waitFor(tester, 'Server connected');
    expect(home, findsNothing);
  }, variant: bothPhones);

  testWidgets('a learner can change their mind about logging out', (
    tester,
  ) async {
    await openSignedIn(tester);
    await askToLogOut(tester);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text(tashi), findsOneWidget);
    expect(accounts.revoked, isEmpty);
  }, variant: bothPhones);

  testWidgets('a learner can log out without internet', (tester) async {
    await openSignedIn(tester);
    lms.online = false;
    await logOut(tester);
    await waitFor(tester, 'Server not reachable');
    await letRequestsFinish(tester);

    lms.online = true;
    await reopen(tester);
    await waitFor(tester, 'Server connected');
    expect(home, findsNothing);
  });

  testWidgets('a renewal that ends after logging out signs nobody in', (
    tester,
  ) async {
    await openSignedIn(tester);
    accounts
      ..expireToken()
      ..holdsTokens = Completer();
    await reopen(tester);
    await waitForHome(tester);
    expect(accounts.tokenRequests, hasLength(2));

    await logOut(tester);
    await waitFor(tester, 'Server connected');
    accounts.holdsTokens!.complete();
    await letRequestsFinish(tester);
    expect(home, findsNothing);
    expect(find.text(ended), findsNothing);

    await reopen(tester);
    await waitFor(tester, 'Server connected');
    expect(home, findsNothing);
  });
}

class _BrokenStorage extends Fake
    with MockPlatformInterfaceMixin
    implements FlutterSecureStoragePlatform {
  @override
  Future<void> write({
    required String key,
    required String value,
    required Map<String, String> options,
  }) => throw PlatformException(code: 'broken');

  @override
  Future<String?> read({
    required String key,
    required Map<String, String> options,
  }) => throw PlatformException(code: 'broken');

  @override
  Future<void> delete({
    required String key,
    required Map<String, String> options,
  }) => throw PlatformException(code: 'broken');
}
