import 'package:flutter_test/flutter_test.dart';

/// Makes the phone one whose screen reader is told what to say, as on an
/// iPhone.
void useVoiceOver(WidgetTester tester) => _use(tester, isTold: true);

/// Makes the phone one whose screen reader finds out by itself what is new, as on
/// Android.
void useTalkBack(WidgetTester tester) => _use(tester, isTold: false);

void _use(WidgetTester tester, {required bool isTold}) {
  final phone = tester.platformDispatcher;
  phone.accessibilityFeaturesTestValue = FakeAccessibilityFeatures(
    supportsAnnounce: isTold,
  );
  addTearDown(phone.clearAccessibilityFeaturesTestValue);
}

/// What the screen reader was told to say since the last time.
List<String> announced(WidgetTester tester) => [
  for (final announcement in tester.takeAnnouncements()) announcement.message,
];
