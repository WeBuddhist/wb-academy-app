import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads the app's own fonts and icons. Without this, Flutter draws every letter
/// in a test as a block of one size, which hides how tall Tibetan is.
///
/// The app has no font for Chinese or for ordinary Vietnamese text. It uses the
/// phone's, so those stay blocks. Call from `setUpAll`.
Future<void> loadRealFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final manifest = await rootBundle.loadString('FontManifest.json');
  for (final font in jsonDecode(manifest) as List<Object?>) {
    final {'family': family as String, 'fonts': files as List<Object?>} =
        font! as Map<String, Object?>;
    final loader = FontLoader(family);
    for (final file in files) {
      final {'asset': asset as String} = file! as Map<String, Object?>;
      loader.addFont(rootBundle.load(asset));
    }
    await loader.load();
  }
}
