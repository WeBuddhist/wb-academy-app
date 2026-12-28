import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/pull_translations.dart';

void main() {
  late Directory translations;
  late Directory app;

  setUp(() {
    final folder = Directory.systemTemp.createTempSync('pull');
    addTearDown(() => folder.deleteSync(recursive: true));
    translations = Directory('${folder.path}/translations')..createSync();
    app = Directory('${folder.path}/app')..createSync();
    _write(app, 'lib/l10n/app_en.arb', {
      'signIn': 'Sign in',
      'hello': 'Hello, {name}',
      '@hello': {
        'placeholders': {
          'name': {'type': 'String'},
        },
      },
      'courses': '{count, plural, =0{None} one{{count} course} other{{count}}}',
      '@courses': {
        'placeholders': {
          'count': {'type': 'int'},
        },
      },
    });
    _git(translations, ['init', '--quiet', '--initial-branch=stage']);
    _translate(translations, 'bo', {'signIn': 'ནང་འཛུལ།'});
    _translate(translations, 'zh', {
      'signIn': '登入',
      'hello': '{name}，您好',
      'courses': '{count, plural, other{{count}}}',
    });
    _translate(translations, 'vi', {'signIn': 'Đăng nhập'});
    _commit(translations);
  });

  Future<String> pull([String revision = 'stage']) => pullTranslations(
    repository: translations.path,
    revision: revision,
    app: app,
  );

  Matcher stopsWith(String message) => throwsA(
    isA<PullFailed>().having((e) => e.message, 'message', contains(message)),
  );

  String textsIn(String language) =>
      File('${app.path}/lib/l10n/app_$language.arb').readAsStringSync();

  test('brings the three languages and leaves English alone', () async {
    final english = textsIn('en');

    await pull();

    expect(textsIn('bo'), contains('ནང་འཛུལ།'));
    expect(textsIn('zh'), contains('登入'));
    expect(textsIn('vi'), contains('Đăng nhập'));
    expect(textsIn('en'), english);
  });

  test('notes which version it brought', () async {
    final version = _git(translations, ['rev-parse', 'HEAD']);

    await pull();

    final note = File('${app.path}/$versionNote').readAsStringSync();
    expect(note, contains(version));
  });

  test('brings back an older version when asked for it', () async {
    final older = _git(translations, ['rev-parse', 'HEAD']);
    _translate(translations, 'vi', {'signIn': 'Newer'});
    _commit(translations);

    await pull(older);

    expect(textsIn('vi'), contains('Đăng nhập'));
  });

  test('lists what still shows in English', () async {
    final report = await pull();

    expect(report, contains('Tibetan: 2 of 3'));
    expect(report, contains('Vietnamese: 2 of 3'));
    expect(report, isNot(contains('Chinese')));
    expect(report, contains('Hello, {name}'));
    expect(report, isNot(contains('Sign in')));
  });

  test('a missing language stops it and keeps the texts of before', () async {
    await pull();
    File('${translations.path}/$translationsFolder/app_bo.arb').deleteSync();
    _translate(translations, 'vi', {'signIn': 'Newer'});
    _commit(translations);

    await expectLater(pull(), stopsWith('Tibetan is missing'));

    expect(textsIn('vi'), contains('Đăng nhập'));
  });

  final mistakes = {
    'a broken file': ('{"signIn": "Đăng nhập",}', 'app_vi.arb'),
    'a file for another language': (
      '{"@@locale": "en", "signIn": "Đăng nhập"}',
      'app_vi.arb',
    ),
    'an empty text': ('{"signIn": " "}', 'signIn'),
    'something that is not a text': ('{"signIn": 3}', 'signIn'),
    'a misspelled name': ('{"hello": "Chào {nmae}"}', '{name}'),
    'a name that English does not have': (
      '{"hello": "Chào {name} {other}"}',
      '{other}',
    ),
    'a missing bracket': ('{"hello": "Chào {name"}', 'hello'),
    'a doubled bracket': ('{"hello": "Chào {{name}}"}', 'hello'),
    'empty brackets': ('{"hello": "Chào {name} {}"}', 'hello'),
    'a misspelled name in a plural': (
      '{"courses": "{count, plural, =0{Không} other{{cuont} khóa}}"}',
      '{cuont}',
    ),
    'a plural that Flutter cannot read': (
      '{"courses": "{count, plural, =0{Không}}"}',
      'courses',
    ),
  };
  for (final MapEntry(key: mistake, value: (file, named)) in mistakes.entries) {
    test('$mistake stops it and says where', () async {
      File('${translations.path}/$translationsFolder/app_vi.arb')
          .writeAsStringSync(file);
      _commit(translations);

      await expectLater(pull(), stopsWith(named));

      expect(File('${app.path}/lib/l10n/app_bo.arb').existsSync(), isFalse);
      expect(File('${app.path}/$versionNote').existsSync(), isFalse);
    });
  }

  test('a plural may have wordings of one word', () async {
    _translate(translations, 'vi', {
      'courses': '{count, plural, =0{Không} other{{count} khóa}}',
    });
    _commit(translations);

    await pull();

    expect(textsIn('vi'), contains('Không'));
  });

  test('a file in another encoding stops it', () async {
    File('${translations.path}/$translationsFolder/app_vi.arb')
        .writeAsBytesSync([0xFF, 0xFE, 0x7B, 0x00, 0x7D, 0x00]);
    _commit(translations);

    await expectLater(pull(), stopsWith('app_vi.arb'));
  });

  test(
    'mistakes in texts the app does not use are no reason to stop',
    () async {
      _translate(translations, 'vi', {
        'signIn': 'Đăng nhập',
        'unused': '',
        'broken': '{}',
      });
      _commit(translations);

      await pull();

      expect(textsIn('vi'), contains('Đăng nhập'));
    },
  );

  test('says so if the translations cannot be reached', () async {
    await expectLater(pull('no-such-branch'), stopsWith('no-such-branch'));
  });
}

void _write(Directory root, String path, Object? json) =>
    File('${root.path}/$path')
      ..createSync(recursive: true)
      ..writeAsStringSync(jsonEncode(json));

void _translate(Directory root, String language, Map<String, String> texts) =>
    _write(root, '$translationsFolder/app_$language.arb', texts);

void _commit(Directory root) {
  _git(root, ['add', '--all']);
  _git(root, [
    '-c',
    'user.name=Test',
    '-c',
    'user.email=test@example.org',
    'commit',
    '--quiet',
    '--message=Texts',
  ]);
}

String _git(Directory root, List<String> arguments) {
  final result = Process.runSync('git', arguments, workingDirectory: root.path);
  if (result.exitCode != 0) throw StateError('${result.stderr}');
  return '${result.stdout}'.trim();
}
