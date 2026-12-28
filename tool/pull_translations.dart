import 'dart:convert';
import 'dart:io';

/// Brings the app's translations from the team's translations repository.
/// Run it with `make pull_translations`. See docs/LOCAL_SETUP.md.
Future<void> main(List<String> arguments) async {
  final app = Directory.current;
  try {
    stdout.writeln(
      await pullTranslations(
        repository: 'https://github.com/WeBuddhist/openedx-translations.git',
        revision: arguments.firstOrNull ?? 'wba-ulmo1-stage',
        app: app,
      ),
    );
  } on PullFailed catch (failure) {
    stderr.writeln('\nStopped: ${failure.message}');
    exitCode = 1;
  }
}

/// Where the translations are kept in their repository.
const translationsFolder = 'translations/wb-academy-app';

/// Says which version of the translations the app has. The app shows it on its
/// licences page, so each release keeps it.
const versionNote = 'assets/licences/translations_version.txt';

const _languages = {
  'bo': 'Tibetan',
  'zh': 'Traditional Chinese',
  'vi': 'Vietnamese',
};

class PullFailed implements Exception {
  const PullFailed(this.message);

  final String message;
}

/// Puts the translations at [revision], a branch or a commit, into [app].
///
/// Returns a report for whoever ran it. Throws [PullFailed] and changes nothing
/// if anything is missing or wrong.
Future<String> pullTranslations({
  required String repository,
  required String revision,
  required Directory app,
}) async {
  final english = _Texts.parse(
    File('${app.path}/lib/l10n/app_en.arb').readAsStringSync(),
  );
  final download = Directory.systemTemp.createTempSync('translations');
  try {
    final version = await _download(repository, revision, download);
    final files = <String, String>{};
    final mistakes = <String>[];
    final untranslated = <String, List<String>>{};
    for (final MapEntry(key: code, value: language) in _languages.entries) {
      final file = File('${download.path}/$translationsFolder/app_$code.arb');
      if (!file.existsSync()) {
        mistakes.add(
          '$language is missing: there is no $translationsFolder/app_$code.arb',
        );
        continue;
      }
      try {
        // Throws a FormatException too if it isn't UTF-8.
        final content = utf8.decode(file.readAsBytesSync());
        final texts = _Texts.parse(content);
        // Flutter refuses a file whose label and name differ.
        if (texts.label case final label? when label != code) {
          throw FormatException('its @@locale is "$label", not "$code"');
        }
        files[code] = content;
        mistakes.addAll(
          english.mistakesIn(texts).map((mistake) => '$language: $mistake'),
        );
        for (final key in english.keysMissingIn(texts)) {
          untranslated.putIfAbsent(key, () => []).add(language);
        }
      } on FormatException catch (mistake) {
        mistakes.add('app_$code.arb is not a valid file: $mistake');
      }
    }
    if (mistakes.isEmpty) {
      mistakes.addAll(await _refusedByFlutter(download, app, files));
    }
    if (mistakes.isNotEmpty) {
      throw PullFailed(
        '${mistakes.join('\n')}\n\nCorrect this in $repository first. '
        'The app still has the translations it had before.',
      );
    }
    files.forEach(
      (code, content) =>
          File('${app.path}/lib/l10n/app_$code.arb').writeAsStringSync(content),
    );
    File('${app.path}/$versionNote')
      ..createSync(recursive: true)
      ..writeAsStringSync('$version\n');
    return [
      'Translations are at version $version.',
      ..._summary(english, untranslated),
    ].join('\n');
  } finally {
    download.deleteSync(recursive: true);
  }
}

/// Says what still shows in English, by the languages each text is missing in.
Iterable<String> _summary(
  _Texts english,
  Map<String, List<String>> untranslated,
) sync* {
  if (untranslated.isEmpty) return;
  final total = english.keys.length;
  yield '\nSome texts still show in English:';
  for (final language in _languages.values) {
    final count = untranslated.values.where((l) => l.contains(language)).length;
    if (count > 0) yield '  $language: $count of $total';
  }
  yield '';
  for (final MapEntry(key: key, value: languages) in untranslated.entries) {
    yield '  $key: ${english[key]}';
    if (languages.length < _languages.length) {
      yield '    only in ${languages.join(' and ')}';
    }
  }
}

/// Downloads only the app's own folder. Returns the full commit number.
Future<String> _download(
  String repository,
  String revision,
  Directory target,
) async {
  Future<String> git(List<String> arguments) async {
    final result = await Process.run(
      'git',
      arguments,
      workingDirectory: target.path,
      // Fail instead of asking for a password.
      environment: {'GIT_TERMINAL_PROMPT': '0'},
    );
    if (result.exitCode != 0) {
      throw PullFailed(
        "Can't get '$revision' from $repository.\n${result.stderr}",
      );
    }
    return '${result.stdout}'.trim();
  }

  await git(['init', '--quiet']);
  await git(['remote', 'add', 'origin', repository]);
  await git(['sparse-checkout', 'set', translationsFolder]);
  await git([
    'fetch',
    '--quiet',
    '--depth=1',
    '--filter=blob:none',
    'origin',
    revision,
  ]);
  await git(['checkout', '--quiet', 'FETCH_HEAD']);
  return git(['rev-parse', 'HEAD']);
}

/// What stops Flutter from building the app's texts with [files], if anything.
/// It tries in a folder of its own in [download], not in the app.
Future<List<String>> _refusedByFlutter(
  Directory download,
  Directory app,
  Map<String, String> files,
) async {
  final trial = Directory('${download.path}/trial')..createSync();
  File('${trial.path}/pubspec.yaml')
      .writeAsStringSync('name: trial\nflutter:\n  generate: true\n');
  File('${app.path}/lib/l10n/app_en.arb').copySync('${trial.path}/app_en.arb');
  files.forEach(
    (code, content) =>
        File('${trial.path}/app_$code.arb').writeAsStringSync(content),
  );
  // The Flutter that this Dart belongs to.
  final flutter = Platform.resolvedExecutable.split('/bin/cache/').first;
  final result = await Process.run('$flutter/bin/flutter', [
    'gen-l10n',
    '--arb-dir=.',
    '--template-arb-file=app_en.arb',
    '--output-localization-file=texts.dart',
  ], workingDirectory: trial.path);
  return [
    if (result.exitCode != 0)
      "Flutter can't use these texts:\n${result.stdout}${result.stderr}".trim(),
  ];
}

/// The texts of one language, as in its .arb file.
class _Texts {
  _Texts._(this._entries);

  /// Throws [FormatException] if [content] isn't such a file.
  factory _Texts.parse(String content) => switch (jsonDecode(content)) {
    final Map<String, Object?> entries => _Texts._(entries),
    _ => throw const FormatException('it holds no texts'),
  };

  static final _name = RegExp(r'\{\s*(\w+)\s*[,}]');

  final Map<String, Object?> _entries;

  /// Which language the file says it is, if it does.
  Object? get label => _entries['@@locale'];

  /// What is wrong in [translation], for the texts that are also in this one.
  Iterable<String> mistakesIn(_Texts translation) sync* {
    for (final key in keys) {
      if (!translation._entries.containsKey(key)) continue;
      final text = translation._entries[key];
      if (text is! String || text.trim().isEmpty) {
        yield '$key has no text';
        continue;
      }
      final expected = _namesIn(this[key]);
      final found = _namesIn(text);
      for (final name in expected.difference(found)) {
        yield '$key leaves out {$name}: $text';
      }
      for (final name in found.difference(expected)) {
        yield "$key has {$name}, which English doesn't: $text";
      }
    }
  }

  Iterable<String> keysMissingIn(_Texts translation) =>
      keys.where((key) => !translation._entries.containsKey(key));

  String operator [](String key) => _entries[key]! as String;

  Iterable<String> get keys =>
      _entries.keys.where((key) => !key.startsWith('@'));

  /// The names in [text] that the app fills in, such as `count` in
  /// `{count, plural, =0{None} other{{count} left}}`.
  static Set<String> _namesIn(String text) {
    final names = <String>{};
    // For each bracket that is open, whether it holds a name. A bracket inside
    // one of those holds a wording, such as `None`.
    final open = <bool>[];
    for (final bracket in RegExp('[{}]').allMatches(text)) {
      if (bracket[0] == '}') {
        if (open.isNotEmpty) open.removeLast();
        continue;
      }
      final holdsName = open.isEmpty || !open.last;
      open.add(holdsName);
      final name = _name.matchAsPrefix(text, bracket.start)?[1];
      if (holdsName && name != null) names.add(name);
    }
    return names;
  }
}
