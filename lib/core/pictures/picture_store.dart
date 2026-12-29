import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Pictures from the server. Each stays on the phone for when there is no
/// internet, until the phone needs the space.
class PictureStore {
  /// Staff can replace a picture under the same address, so an older one is
  /// asked for again.
  static const _fresh = Duration(days: 7);

  static const _patience = Duration(seconds: 30);

  final _client = HttpClient()..connectionTimeout = const Duration(seconds: 15);

  /// Throws an [Exception] if the picture can't be had.
  Future<Uint8List> load(Uri address) async {
    final file = await _file(address);
    if (await _age(file) case final age? when age < _fresh) {
      return file.readAsBytes();
    }
    try {
      final picture = await _download(address).timeout(_patience);
      await _keep(file, picture);
      return picture;
    } on Exception {
      if (await file.exists()) return file.readAsBytes();
      rethrow;
    }
  }

  /// Forgets a picture that turned out to be something else.
  Future<void> delete(Uri address) => _ifItWorks(() async {
    await (await _file(address)).delete();
  });

  Future<void> clear() => _ifItWorks(() async {
    await (await _folder).delete(recursive: true);
  });

  Future<Uint8List> _download(Uri address) async {
    final response = await (await _client.getUrl(address)).close();
    if (response.statusCode != HttpStatus.ok) {
      await response.drain<void>();
      throw HttpException('${response.statusCode}', uri: address);
    }
    return consolidateHttpClientResponseBytes(response);
  }

  Future<void> _keep(File file, Uint8List picture) => _ifItWorks(() async {
    await file.parent.create(recursive: true);
    // Under another name first, so that half a picture never counts as one.
    final half = await File('${file.path}.half').writeAsBytes(picture);
    await half.rename(file.path);
  });

  static Future<Duration?> _age(File file) async => await file.exists()
      ? DateTime.now().difference(await file.lastModified())
      : null;

  Future<File> _file(Uri address) async =>
      File('${(await _folder).path}/${sha1.convert(utf8.encode('$address'))}');

  Future<Directory> get _folder async =>
      Directory('${(await getApplicationCacheDirectory()).path}/pictures');

  static Future<void> _ifItWorks(Future<void> Function() action) async {
    try {
      await action();
    } on IOException {
      // The picture is then downloaded each time.
    }
  }
}
