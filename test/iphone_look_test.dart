import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wb_academy/core/parts/app_icon.dart';

import 'auth/sign_in_steps.dart';
import 'both_phones.dart';
import 'fake_accounts.dart';
import 'fake_lms.dart';
import 'open_app.dart';

/// What only an iPhone has, see docs/adr/0004.
void main() {
  setUp(() async {
    useNewPhone();
    (await FakeLms.start()).answer = FakeAccounts().answer;
  });

  Future<void> openProfile(WidgetTester tester) async {
    useTallScreen(tester);
    await openSignInScreen(tester);
    await signIn(tester);
    await waitForHome(tester);
  }

  Future<void> openThemes(WidgetTester tester) async {
    await openProfile(tester);
    await tester.tap(find.text('Theme'));
    await tester.pumpAndSettle();
    expect(find.text('Light'), findsOneWidget);
  }

  void expectClosedWithoutChoosing() {
    expect(find.text('Light'), findsNothing);
    expect(find.text('Same as phone'), findsOneWidget);
  }

  testWidgets('Profile has Apple\'s parts, and none of Google\'s', (
    tester,
  ) async {
    await openThemes(tester);
    expect(find.byType(CupertinoTabBar), findsOneWidget);
    expect(find.byType(CupertinoListSection), findsWidgets);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(ListTile), findsNothing);
    expect(find.byType(BottomSheet), findsNothing);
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
      r'cupertino_ui\.dart|\b(NavigationBar|AlertDialog|showDialog'
      r'|showModalBottomSheet|RefreshIndicator)\b',
    );
    final wrong = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            !file.path.startsWith('lib/core/parts/') &&
            !file.path.startsWith('lib/trial/') &&
            ofOnePhone.hasMatch(file.readAsStringSync()))
          file.path,
    ];
    expect(wrong, isEmpty, reason: 'Use or add a part in lib/core/parts/');
  });
}
