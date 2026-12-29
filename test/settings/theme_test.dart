import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/sign_in_steps.dart';
import '../both_phones.dart';
import '../fake_accounts.dart';
import '../fake_lms.dart';
import '../open_app.dart';

void main() {
  setUp(() async {
    useNewPhone();
    final lms = await FakeLms.start();
    lms.answer = FakeAccounts().answer;
  });

  void setPhone(WidgetTester tester, Brightness brightness) {
    tester.platformDispatcher.platformBrightnessTestValue = brightness;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
  }

  Brightness shown(WidgetTester tester) =>
      Theme.of(tester.element(find.text(tashi))).brightness;

  Future<void> chooseTheme(WidgetTester tester, String theme) async {
    await tester.tap(find.text('Theme'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(theme).last);
    await tester.pumpAndSettle();
  }

  testWidgets('is dark or light as the phone is', (tester) async {
    setPhone(tester, Brightness.dark);
    await openSignInScreen(tester);
    await signIn(tester);
    await waitForHome(tester);
    expect(shown(tester), Brightness.dark);

    setPhone(tester, Brightness.light);
    await tester.pumpAndSettle();
    expect(shown(tester), Brightness.light);
  });

  testWidgets('a learner chooses, and the app remembers it', (tester) async {
    await openSignInScreen(tester);
    await signIn(tester);
    await waitForHome(tester);

    await chooseTheme(tester, 'Dark');
    expect(shown(tester), Brightness.dark);

    await openApp(tester, 'staging');
    await waitForHome(tester);
    await tester.pumpAndSettle();
    expect(shown(tester), Brightness.dark);

    await chooseTheme(tester, 'Same as phone');
    expect(shown(tester), Brightness.light);
  }, variant: bothPhones);

  testWidgets('choosing a theme keeps the language', (tester) async {
    await openSignInScreen(tester);
    await signIn(tester);
    await waitForHome(tester);
    await tester.tap(find.text('Language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tiếng Việt'));
    await tester.pumpAndSettle();

    await chooseTheme(tester, 'Dark');

    expect(find.text('Tiếng Việt'), findsOneWidget);
    expect(shown(tester), Brightness.dark);
  });
}
