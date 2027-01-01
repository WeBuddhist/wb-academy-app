import '../core/settings/app_language.dart';
import '../core/settings/preferences_cubit.dart';

/// The name of a transcript's [language], in that language. The server calls it
/// by a code, such as `bo` or `zh_HANT`.
String transcriptLanguageName(String language) {
  final code = _code(language);
  for (final it in AppLanguage.values) {
    if (_code(it.code) == code) return it.label;
  }
  return _names[code] ?? _names[code.split('-').first] ?? language;
}

/// The [transcripts] by their language, in another order: first the one that the
/// learner chose before, then the one in the language of the app.
Map<String, T> bestTranscriptsFirst<T>(
  Map<String, T> transcripts,
  Preferences preferences,
) {
  final app = preferences.language;
  bool isChosen(String code) => code == preferences.transcriptLanguage;
  bool isApps(String code) => _code(code) == _code(app.code);
  // The app only has Traditional Chinese.
  bool isTraditional(String code) =>
      app == AppLanguage.traditionalChinese &&
      _traditional.contains(_code(code));
  bool isSimilar(String code) =>
      _code(code).split('-').first == app.locale.languageCode;
  return {
    for (final suits in [isChosen, isApps, isTraditional, isSimilar])
      for (final MapEntry(:key, :value) in transcripts.entries)
        if (suits(key)) key: value,
    // Those that are in already stay where they are.
    ...transcripts,
  };
}

String _code(String language) => language.toLowerCase().replaceAll('_', '-');

const _traditional = {'zh-hant', 'zh-tw', 'zh-hk'};

/// Others than the app's own, and what else the server calls those.
const _names = {
  'ar': 'العربية',
  'de': 'Deutsch',
  'dz': 'རྫོང་ཁ',
  'es': 'Español',
  'fr': 'Français',
  'hi': 'हिन्दी',
  'id': 'Bahasa Indonesia',
  'it': 'Italiano',
  'ja': '日本語',
  'ko': '한국어',
  'mn': 'Монгол',
  'ne': 'नेपाली',
  'nl': 'Nederlands',
  'pl': 'Polski',
  'pt': 'Português',
  'ru': 'Русский',
  'th': 'ไทย',
  'uk': 'Українська',
  'zh': '中文',
  'zh-cn': '简体中文',
  'zh-hans': '简体中文',
  'zh-tw': '繁體中文',
};
