import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wb_academy/core/settings/app_settings.dart';

/// Android and iOS need each version's name before the app starts, so it is
/// written in three places. The home screen and the app must agree.
void main() {
  for (final version in ['local', 'staging', 'production']) {
    final name = AppSettings.forVersion(version).appName;

    test('Android calls the $version version $name', () {
      final strings = File('android/app/src/$version/res/values/strings.xml')
          .readAsStringSync();

      expect(strings, contains('<string name="app_name">$name</string>'));
    });

    test('iOS calls the $version version $name', () {
      final project = File('ios/Runner.xcodeproj/project.pbxproj')
          .readAsStringSync();
      final names = {
        for (final match in RegExp(
          r'APP_DISPLAY_NAME = "([^"]+)";.*?name = "([^"]+)";',
          dotAll: true,
        ).allMatches(project))
          match[2]: match[1],
      };

      for (final build in ['Debug', 'Profile', 'Release']) {
        expect(names['$build-$version'], name, reason: '$build-$version');
      }
    });
  }
}
