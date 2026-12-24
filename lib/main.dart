import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/server/server_check.dart';
import 'core/settings/app_settings.dart';

void main() {
  const localServer = String.fromEnvironment('LOCAL_SERVER');
  runApp(
    WbAcademyApp(
      settings: AppSettings.forVersion(appFlavor, localServer: localServer),
      checkServer: isServerReachable,
    ),
  );
}
