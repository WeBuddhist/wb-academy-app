import 'package:flutter/widgets.dart';

import '../../l10n/texts.dart';

/// The languages of the app, each named in itself.
enum AppLanguage {
  english('English', Locale('en')),
  tibetan('བོད་སྐད་', Locale('bo')),
  traditionalChinese('繁體中文', Locale('zh', 'HK')),
  vietnamese('Tiếng Việt', Locale('vi'));

  const AppLanguage(this.label, this.locale);

  final String label;
  final Locale locale;

  /// What the server calls it, such as `zh-HK`.
  String get code => locale.toLanguageTag();

  /// The languages this copy of the app has texts for. A developer who hasn't
  /// run `make pull_translations` only has English.
  static final List<AppLanguage> available = [
    for (final language in values)
      if (Texts.delegate.isSupported(language.locale)) language,
  ];

  /// The first of the phone's languages that the app has, or else English.
  /// Phones in Simplified Chinese get Traditional Chinese.
  static AppLanguage get ofPhone {
    for (final wanted in WidgetsBinding.instance.platformDispatcher.locales) {
      for (final language in available) {
        if (language.locale.languageCode == wanted.languageCode) {
          return language;
        }
      }
    }
    return english;
  }
}
