import 'package:flutter/services.dart';

import '../core/settings/app_settings.dart';
import 'trial_app.dart';

/// Starts the lesson trial instead of the app:
///
///     flutter run --flavor staging -t lib/trial/main_lessons.dart
void main() {
  const localServer = String.fromEnvironment('LOCAL_SERVER');
  startLessonTrial(AppSettings.forVersion(appFlavor, localServer: localServer));
}
