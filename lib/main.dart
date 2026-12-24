import 'package:flutter/services.dart';

import 'app.dart';
import 'core/settings/app_settings.dart';

void main() {
  const localServer = String.fromEnvironment('LOCAL_SERVER');
  startApp(AppSettings.forVersion(appFlavor, localServer: localServer));
}
