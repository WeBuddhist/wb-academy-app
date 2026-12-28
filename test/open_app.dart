import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:wb_academy/app.dart';
import 'package:wb_academy/core/settings/app_settings.dart';

/// Gives the test an empty phone of its own. Call from `setUp`.
///
/// Returns the folder that holds the app's files. The phone's secure storage
/// is separate: on an iPhone it outlives the app.
Directory useNewPhone() {
  final files = Directory.systemTemp.createTempSync('wb_academy');
  addTearDown(() => files.deleteSync(recursive: true));
  FlutterSecureStorage.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  PathProviderPlatform.instance = _Folders(files.path);
  // Flutter keeps these from one test to the next.
  LicenseRegistry.reset();
  rootBundle.clear();
  return files;
}

/// Opens the app from the beginning, as after closing it.
Future<void> openApp(WidgetTester tester, String version) async {
  await tester.pumpWidget(const SizedBox());
  await startApp(AppSettings.forVersion(version));
  await tester.pump(Duration.zero);
}

class _Folders extends PathProviderPlatform {
  _Folders(this._path);

  final String _path;

  @override
  Future<String?> getApplicationSupportPath() async => _path;
}
