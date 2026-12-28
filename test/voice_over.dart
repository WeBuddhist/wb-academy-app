import 'package:flutter_test/flutter_test.dart';

/// Makes the phone one whose screen reader is told what to say, as on an
/// iPhone. Android's finds out by itself.
void useVoiceOver(WidgetTester tester) {
  final phone = tester.platformDispatcher;
  phone.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
    supportsAnnounce: true,
  );
  addTearDown(phone.clearAccessibilityFeaturesTestValue);
}

/// What the screen reader was told to say since the last time.
List<String> announced(WidgetTester tester) => [
  for (final announcement in tester.takeAnnouncements()) announcement.message,
];
