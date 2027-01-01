import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wb_academy/core/settings/app_settings.dart';

/// The stores recognise our app only by these IDs. If one changes, learners
/// would get a second app instead of an update. See decision record 0001.
void main() {
  test('Android production keeps the live Google Play ID', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    final ids = RegExp(
      r'^\s*(applicationId.*)$',
      multiLine: true,
    ).allMatches(gradle).map((match) => match[1]);

    // Every line that sets or changes an ID, in the order of the versions.
    expect(ids, [
      'applicationId = "org.webuddhist.academy.local"',
      'applicationId = "org.webuddhist.academy.staging"',
      'applicationId = "org.sherab.app"',
    ]);
  });

  test('the app knows its own ID, which YouTube asks for', () {
    String idOf(String version) => AppSettings.forVersion(version).appId;

    for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
      debugDefaultTargetPlatformOverride = platform;
      expect(idOf('local'), 'org.webuddhist.academy.local');
      expect(idOf('staging'), 'org.webuddhist.academy.staging');
      expect(
        idOf('production'),
        platform == TargetPlatform.iOS
            ? 'org.sherab.app.stage'
            : 'org.sherab.app',
      );
    }
    debugDefaultTargetPlatformOverride = null;
  });

  test('Android keeps the native app\'s first screen name', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();

    expect(manifest, contains('android:name="org.openedx.app.AppActivity"'));
  });

  test('iOS production keeps the live App Store ID', () {
    final project = File('ios/Runner.xcodeproj/project.pbxproj')
        .readAsStringSync();
    final ids =
        RegExp(
              r'PRODUCT_BUNDLE_IDENTIFIER = ([^;]+);.*?name = "?([^";]+)"?;',
              dotAll: true,
            )
            .allMatches(project)
            .where((match) => !match[1]!.contains('RunnerTests'))
            .map((match) => '${match[2]}: ${match[1]}')
            .toSet();

    expect(ids, {
      for (final build in ['Debug', 'Profile', 'Release']) ...{
        '$build-local: org.webuddhist.academy.local',
        '$build-staging: org.webuddhist.academy.staging',
        '$build-production: org.sherab.app.stage',
      },
    });
  });
}
