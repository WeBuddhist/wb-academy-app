import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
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

import 'pages_asking.dart';

/// Gives the test an empty phone of its own. Call from `setUp`.
///
/// Returns the folder that holds the app's files. The phone's secure storage
/// is separate: on an iPhone it outlives the app.
Directory useNewPhone() {
  final files = Directory.systemTemp.createTempSync('wb_academy');
  addTearDown(() => files.deleteSync(recursive: true));
  PagesAsking.startOver();
  FlutterSecureStorage.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  PathProviderPlatform.instance = _Folders(files.path);
  // A test that opens the app twice has two, one after the other.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  // Flutter keeps these from one test to the next.
  LicenseRegistry.reset();
  PaintingBinding.instance.imageCache
    ..clear()
    ..clearLiveImages();
  rootBundle.clear();
  return files;
}

/// Makes the screen as wide as on an ordinary phone, and so high that all the
/// courses fit. Flutter's own is lower.
void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 1200) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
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
  Future<String?> getApplicationSupportPath() async => '$_path/support';

  @override
  Future<String?> getApplicationCachePath() async => '$_path/cache';
}
