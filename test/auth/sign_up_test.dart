import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wb_academy/core/parts/boxes.dart';
import 'package:wb_academy/core/parts/buttons.dart';
import 'package:wb_academy/core/parts/wait.dart';

import '../both_phones.dart';
import '../fake_accounts.dart';
import '../fake_browser.dart';
import '../fake_lms.dart';
import '../open_app.dart';
import '../voice_over.dart';
import '../wait_for.dart';
import 'field.dart';
import 'sign_in_steps.dart';

/// What the app says is wrong with the field called [label].
String? mistakeIn(String label) =>
    field(label)
        .evaluate()
        .map((field) => (field.widget as TextBox).mistake)
        .single;

void main() {
  late FakeLms lms;
  late FakeAccounts accounts;

  setUp(() async {
    useNewPhone();
    lms = await FakeLms.start();
    accounts = FakeAccounts();
    lms.answer = accounts.answer;
  });

  Future<void> openSignUpScreen(WidgetTester tester) async {
    await openApp(tester, 'staging');
    await waitFor(tester, 'Server connected');
    await tester.ensureVisible(find.text('Create account'));
    await tester.tap(find.text('Create account'));
    // Not until it settles: the app waits for the server first.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> send(WidgetTester tester) async {
    final button = find.widgetWithText(MainButton, 'Create account');
    await tester.pumpAndSettle();
    await tester.ensureVisible(button);
    await tester.pump();
    await tester.tap(button);
    await tester.pump();
  }

  Future<void> tap(WidgetTester tester, String text, {Type? of}) async {
    final found = of == null ? find.text(text) : find.widgetWithText(of, text);
    await tester.pumpAndSettle();
    await tester.ensureVisible(found);
    await tester.pump();
    await tester.tap(found);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  /// Answers every question that must be answered, for a new learner.
  Future<void> fillIn(
    WidgetTester tester, {
    String username = 'pema',
    String email = 'pema@example.org',
    String password = 'quiet mountain',
  }) async {
    await waitFor(tester, 'Full Name');
    await tester.enterText(field('Full Name'), 'Pema Lhamo');
    await tester.enterText(field('Public Username'), username);
    await tester.enterText(field('Email'), email);
    await tester.enterText(field('Password'), password);
  }

  testWidgets('a visitor creates an account and is signed in', (tester) async {
    await openSignUpScreen(tester);
    await fillIn(tester);
    await send(tester);

    await waitForHome(tester, name: 'Pema Lhamo');
    await letRequestsFinish(tester);
    // Questions without an answer are left out.
    expect(accounts.signUps.single, {
      'name': 'Pema Lhamo',
      'username': 'pema',
      'email': 'pema@example.org',
      'password': 'quiet mountain',
    });
  });

  testWidgets('an outline shows until the questions are there', (tester) async {
    final form = Completer<void>();
    lms.answer = (request) async {
      if (request.uri.path == '/user_api/v1/account/registration/') {
        await form.future;
      }
      accounts.answer(request);
    };
    await openSignUpScreen(tester);
    expect(find.bySemanticsLabel('Please wait'), findsOneWidget);
    expect(find.byType(Wait), findsNothing);

    form.complete();
    await waitFor(tester, 'Full Name');
    expect(find.bySemanticsLabel('Please wait'), findsNothing);
  });

  testWidgets('mistakes are explained next to the field, without asking', (
    tester,
  ) async {
    await openSignUpScreen(tester);
    await waitFor(tester, 'Full Name');
    await send(tester);
    expect(find.text('Please fill this in'), findsNWidgets(4));

    await fillIn(tester, username: 'p', email: 'pema', password: 'short');
    await send(tester);
    expect(mistakeIn('Full Name'), isNull);
    expect(mistakeIn('Public Username'), 'Use at least 2 characters');
    expect(mistakeIn('Email'), 'Invalid email address');
    expect(mistakeIn('Password'), 'Use at least 8 characters');

    await fillIn(tester, username: 'p' * 31, password: 'long' * 20);
    await send(tester);
    expect(mistakeIn('Public Username'), 'Use no more than 30 characters');
    expect(mistakeIn('Password'), 'Use no more than 75 characters');
    expect(accounts.signUps, isEmpty);
  });

  testWidgets('what the server refuses is explained next to the field', (
    tester,
  ) async {
    await openSignUpScreen(tester);
    await fillIn(tester, username: 'tashi', email: 'tashi@example.org');
    await send(tester);
    await waitFor(tester, 'It looks like this username is already taken');
    expect(
      mistakeIn('Email'),
      'This email is already associated with an account',
    );

    await fillIn(tester, username: 'pe ma', password: 'password');
    await send(tester);
    await waitFor(tester, 'This password is too common.');
    expect(
      mistakeIn('Public Username'),
      'Usernames can only contain letters and numerals',
    );
    expect(mistakeIn('Email'), isNull);

    await fillIn(tester);
    await send(tester);
    await waitForHome(tester, name: 'Pema Lhamo');
    await letRequestsFinish(tester);
  });

  testWidgets('a mistake is gone once the visitor corrects it', (tester) async {
    await openSignUpScreen(tester);
    await waitFor(tester, 'Full Name');
    await send(tester);
    await tester.pumpAndSettle();
    expect(find.text('Please fill this in'), findsNWidgets(4));

    await tester.ensureVisible(field('Password'));
    await tester.enterText(field('Password'), 'q');
    await tester.pumpAndSettle();
    expect(find.text('Please fill this in'), findsNWidgets(3));
    // The page doesn't jump to another mistake meanwhile.
    expect(field('Password').hitTestable(), findsOneWidget);
  });

  testWidgets('the first mistake is brought into view', (tester) async {
    await openSignUpScreen(tester);
    await waitFor(tester, 'Full Name');
    await send(tester);
    await tester.pumpAndSettle();

    expect(field('Full Name').hitTestable(), findsOneWidget);
  });

  testWidgets('and at once for someone who asked for less movement', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(reduceMotion: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await openSignUpScreen(tester);
    await waitFor(tester, 'Full Name');
    await send(tester);
    await tester.pump();
    final name = find.text('Full Name', skipOffstage: false);
    final place = tester.getTopLeft(name);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(name), place);
    expect(place.dy, greaterThan(0));
  });

  testWidgets('choosing from a list does not bring the keyboard back', (
    tester,
  ) async {
    await openSignUpScreen(tester);
    await waitFor(tester, 'Full Name');
    await tap(tester, 'Show optional fields');
    await tester.ensureVisible(field('Full Name'));
    await tester.pumpAndSettle();
    await tester.tap(field('Full Name'));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isTrue);

    await tap(tester, 'Gender');
    await tap(tester, 'Female');
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
  }, variant: bothPhones);

  testWidgets('optional questions show when asked for, and are sent', (
    tester,
  ) async {
    await openSignUpScreen(tester);
    await fillIn(tester);
    expect(find.text('Gender'), findsNothing);
    await tap(tester, 'Show optional fields');

    await tap(tester, 'Gender');
    await tap(tester, 'Female');
    expect(find.text('Female'), findsOneWidget);
    await tap(tester, 'Year of birth');
    await tap(tester, '2025');
    await tap(tester, 'Year of birth');
    await tap(tester, '--');
    expect(find.text('2025'), findsNothing);
    await tester.enterText(field('Mailing address'), 'Dharamshala');

    // Hidden answers still count.
    await tap(tester, 'Hide optional fields');
    expect(find.text('Gender'), findsNothing);
    await send(tester);
    await waitForHome(tester, name: 'Pema Lhamo');
    await letRequestsFinish(tester);
    final sent = accounts.signUps.single;
    expect(sent['gender'], 'f');
    expect(sent['mailing_address'], 'Dharamshala');
    expect(sent, isNot(contains('year_of_birth')));
  });

  testWidgets('a mistake in a hidden question shows it again', (tester) async {
    await openSignUpScreen(tester);
    await fillIn(tester);
    await tap(tester, 'Show optional fields');
    const goals = "Tell us why you're interested in WeBuddhist Academy";
    await tester.enterText(field(goals), '?');
    await tap(tester, 'Hide optional fields');
    await send(tester);

    await waitFor(tester, 'Tell us a little more');
    await tester.pumpAndSettle();
    expect(field(goals).hitTestable(), findsOneWidget);
  });

  // Only a real iPhone clears the field, so this checks what the app asks of it.
  testWidgets(
    'an iPhone is not asked for a strong password, which clears what is typed',
    (tester) async {
      await openSignUpScreen(tester);
      await waitFor(tester, 'Full Name');
      await tester.showKeyboard(field('Password'));

      final autofill = tester.testTextInput.setClientArgs!['autofill'] as Map;
      expect(
        autofill['hints'],
        defaultTargetPlatform == TargetPlatform.iOS
            ? ['password']
            : ['newPassword'],
      );
    },
    variant: bothPhones,
  );

  testWidgets('spaces around the answers do no harm, even in the password', (
    tester,
  ) async {
    await openSignUpScreen(tester);
    await fillIn(
      tester,
      username: ' pema ',
      email: ' pema@example.org ',
      password: 'quiet mountain ',
    );
    await send(tester);

    await waitForHome(tester, name: 'Pema Lhamo');
    await letRequestsFinish(tester);
  });

  testWidgets('the form is the one the server describes', (tester) async {
    accounts.signUpFields = [
      {'name': 'email', 'label': 'Email', 'type': 'email', 'required': true},
      {'name': 'password', 'label': 'Password', 'type': 'password'},
      {'name': 'username', 'label': 'Username', 'type': 'text'},
      {'name': 'name', 'label': 'Name', 'type': 'text', 'required': true},
      {
        'name': 'country',
        'label': 'Country',
        'type': 'select',
        'required': true,
        'options': [
          {'value': '', 'name': '--', 'default': true},
          {'value': 'BT', 'name': 'Bhutan'},
        ],
      },
      {
        'name': 'rules',
        'label': 'I agree',
        'type': 'checkbox',
        'required': true,
      },
      {'name': 'town', 'label': 'Town', 'type': 'brand new', 'required': true},
      {'name': 'extra', 'label': 'Extra', 'type': 'brand new'},
      {'name': 'broken'},
    ];
    await openSignUpScreen(tester);
    await waitFor(tester, 'Country');
    await send(tester);
    expect(find.text('Please fill this in'), findsNWidgets(5));
    // An iPhone's screen reader is told, see below.
    expect(
      tester.getSemantics(find.text('I agree')),
      isSemantics(
        isLiveRegion: defaultTargetPlatform == TargetPlatform.android,
      ),
    );

    await tester.enterText(field('Email'), 'pema@example.org');
    await tester.enterText(field('Name'), 'Pema Lhamo');
    await tester.enterText(field('Town'), 'Paro');
    await tap(tester, 'Country');
    await tap(tester, 'Bhutan');
    await tap(tester, 'I agree');
    await tap(tester, 'Show optional fields');
    expect(find.text('Extra'), findsNothing);
    await tester.enterText(field('Username'), 'pema');
    await tester.enterText(field('Password'), 'quiet mountain');
    await send(tester);

    await waitForHome(tester, name: 'Pema Lhamo');
    await letRequestsFinish(tester);
    final sent = accounts.signUps.single;
    expect(
      (sent['country'], sent['rules'], sent['town']),
      ('BT', 'true', 'Paro'),
    );
  }, variant: bothPhones);

  testWidgets('the terms the server asks people to accept are shown', (
    tester,
  ) async {
    final form = File('test/sign_up_forms/en.json').readAsStringSync();
    accounts.signUpFields = [
      ...((jsonDecode(form) as Map)['fields'] as List).cast(),
      {
        'name': 'honor_code',
        'label': "By creating an account, you agree to the \n        <a href='https://example.org/tos'>Terms of Service</a>.",
        'type': 'plaintext',
        'required': true,
      },
    ];
    await openSignUpScreen(tester);
    await fillIn(tester);
    expect(
      find.text('By creating an account, you agree to the Terms of Service.'),
      findsOneWidget,
    );
    await send(tester);

    await waitForHome(tester, name: 'Pema Lhamo');
    await letRequestsFinish(tester);
    expect(accounts.signUps.single['honor_code'], 'true');
  });

  testWidgets('a screen reader says the name of each field, once', (
    tester,
  ) async {
    await openSignUpScreen(tester);
    await waitFor(tester, 'Full Name');
    await tap(tester, 'Show optional fields');
    await tester.pumpAndSettle();
    for (final label in [
      'Full Name',
      'Public Username',
      'Email',
      'Password',
      'Mailing address',
    ]) {
      expect(
        find.semantics.byLabel(label).evaluate().single,
        isSemantics(label: label, isTextField: true),
      );
    }
  }, variant: bothPhones);

  testWidgets('a screen reader on an iPhone says what is wrong', (
    tester,
  ) async {
    useVoiceOver(tester);
    await openSignUpScreen(tester);
    await waitFor(tester, 'Full Name');
    await send(tester);
    await tester.pumpAndSettle();
    expect(announced(tester), ['Full Name. Please fill this in']);

    await fillIn(tester);
    accounts.hadTooMany = true;
    await send(tester);
    await waitFor(tester, 'Too many tries. Please try again later');
    await tester.pump();
    expect(announced(tester), ['Too many tries. Please try again later']);
  });

  testWidgets('the form can be asked for again', (tester) async {
    await openApp(tester, 'staging');
    await waitFor(tester, 'Server connected');
    lms.online = false;
    await tap(tester, 'Create account');
    await waitFor(tester, 'Slow or no internet connection');

    lms.online = true;
    lms.answer = (request) {
      request.response.write('<h1>Welcome to the hotel Wi-Fi</h1>');
      request.response.close();
    };
    await tap(tester, 'Try Again');
    await waitFor(tester, 'Something went wrong');

    lms.answer = accounts.answer;
    await tap(tester, 'Try Again');
    await fillIn(tester);
  });

  testWidgets('trouble while sending keeps the answers', (tester) async {
    await openSignUpScreen(tester);
    await fillIn(tester);

    accounts.hadTooMany = true;
    await send(tester);
    await waitFor(tester, 'Too many tries. Please try again later');

    lms.online = false;
    await send(tester);
    await waitFor(tester, 'Slow or no internet connection');

    lms.online = true;
    accounts.hadTooMany = false;
    await send(tester);
    await waitForHome(tester, name: 'Pema Lhamo');
    await letRequestsFinish(tester);
  });

  for (final (status, body, message) in [
    (403, 'Not allowed here', 'Something went wrong'),
    (500, '<h1>500</h1>', 'Something went wrong'),
    (200, '<h1>Welcome to the hotel Wi-Fi</h1>', 'Something went wrong'),
    (
      400,
      '{"error_message": [{"user_message": "We are full this week."}]}',
      'We are full this week.',
    ),
  ]) {
    testWidgets('the answer $status $body is explained', (tester) async {
      await openSignUpScreen(tester);
      await fillIn(tester);
      lms.answer = (request) {
        request.response.statusCode = status;
        request.response.write(body);
        request.response.close();
      };
      await send(tester);
      await waitFor(tester, message);
    });
  }

  testWidgets('an account that is made but not signed in is not made twice', (
    tester,
  ) async {
    await openSignUpScreen(tester);
    await fillIn(tester);
    accounts.tokenAnswer = (status: 500, body: '<h1>500</h1>');
    await send(tester);
    await waitFor(tester, 'Your account is ready. Please sign in.');
    await tester.pumpAndSettle();
    expect(find.text('pema@example.org'), findsOneWidget);

    accounts.tokenAnswer = null;
    await tester.enterText(field('Password'), 'quiet mountain');
    await tap(tester, 'Sign in', of: MainButton);
    await waitForHome(tester, name: 'Pema Lhamo');
    await letRequestsFinish(tester);
    expect(accounts.signUps, hasLength(1));
  });

  testWidgets('pressing twice makes one account', (tester) async {
    await openSignUpScreen(tester);
    await fillIn(tester);
    await send(tester);
    await tester.tap(find.byType(MainButton), warnIfMissed: false);

    await waitForHome(tester, name: 'Pema Lhamo');
    await letRequestsFinish(tester);
    expect(accounts.signUps, hasLength(1));
  });

  testWidgets('leaving while the account is made signs nobody in', (
    tester,
  ) async {
    await openSignUpScreen(tester);
    await fillIn(tester);
    await send(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await letRequestsFinish(tester);

    expect(tester.takeException(), isNull);
    expect(accounts.signUps, hasLength(1));
    expect(accounts.tokenRequests, isEmpty);
    expect(find.text('Create account'), findsOneWidget);
  });

  testWidgets('a sign-in that fails while the screen closes opens nothing', (
    tester,
  ) async {
    await openSignUpScreen(tester);
    await fillIn(tester);
    final answer = Completer<void>();
    accounts
      ..tokenAnswer = (status: 500, body: '<h1>500</h1>')
      ..holdsTokens = answer;
    await send(tester);
    await waitUntil(tester, () => accounts.tokenRequests.isNotEmpty);
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    answer.complete();
    // The answer arrives, but the screen has no time to finish closing.
    await letRequestsFinish(tester);
    await tester.pumpAndSettle();
    expect(find.text('Server connected'), findsOneWidget);

    accounts
      ..tokenAnswer = null
      ..holdsTokens = null;
    await tap(tester, 'Sign in');
    await signIn(
      tester,
      username: 'pema@example.org',
      password: 'quiet mountain',
    );
    await waitForHome(tester, name: 'Pema Lhamo');
    await letRequestsFinish(tester);
  });

  testWidgets('sign in and create account lead to each other', (tester) async {
    await openSignInScreen(tester);
    await tap(tester, 'Create account');
    await waitFor(tester, 'Full Name');
    await tap(tester, 'Sign in');
    await tester.pumpAndSettle();
    await signIn(tester);
    await waitForHome(tester);
  });

  testWidgets('a visitor can read the privacy policy first', (tester) async {
    final browser = FakeBrowser.install();
    await openSignUpScreen(tester);
    await waitFor(tester, 'Full Name');
    await tap(tester, 'Privacy policy');
    expect(browser.opened, ['https://staging.sherab.org/privacy']);

    browser.closesEarly = true;
    await tap(tester, 'Privacy policy');
    expect(browser.opened, hasLength(2));
    expect(find.text('Something went wrong'), findsNothing);

    browser.offline = true;
    await tap(tester, 'Privacy policy');
    expect(browser.opened, hasLength(3));
    expect(find.text('Something went wrong'), findsNothing);

    browser.works = false;
    await tap(tester, 'Privacy policy');
    expect(find.text('Something went wrong'), findsOneWidget);
  }, variant: bothPhones);
}
