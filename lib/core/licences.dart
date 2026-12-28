import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Adds what we owe credit for to the app's licences page. Flutter lists the
/// packages the app is made with by itself.
void addLicences() => LicenseRegistry.addLicense(() async* {
  for (final MapEntry(key: name, value: file) in _files.entries) {
    yield LicenseEntryWithLineBreaks([
      name,
    ], await rootBundle.loadString('assets/licences/$file.txt'));
  }
  if (await _translationsVersion() case final version?) {
    yield LicenseEntryWithLineBreaks([
      _translations,
    ], 'This app has version $version of the translations.');
  }
});

const _translations = 'Open edX translations';
const _files = {
  _translations: 'translations',
  'DM Sans': 'dm_sans',
  'Cormorant Garamond': 'cormorant_garamond',
  'Noto Serif Tibetan': 'noto_serif_tibetan',
};

/// Which translations this copy of the app has. A developer's copy may have
/// none; see docs/LOCAL_SETUP.md.
Future<String?> _translationsVersion() async {
  try {
    final note = await rootBundle.loadString(
      'assets/licences/translations_version.txt',
    );
    return note.trim();
  } on FlutterError {
    return null;
  }
}
