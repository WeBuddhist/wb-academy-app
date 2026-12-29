import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:path_provider/path_provider.dart';

/// Pictures from the server. Each stays on the phone for when there is no
/// internet, until the phone needs the space.
class PictureStore {
  /// Staff can replace a picture under the same address, so an older one is
  /// asked for again. Until the new one is there, the old one shows.
  static const _fresh = Duration(days: 7);

  static const _patience = Duration(seconds: 30);

  final _client = HttpClient()..connectionTimeout = const Duration(seconds: 15);

  /// Changes when the pictures are cleared.
  Object _cleared = Object();

  /// Throws an [Exception] if the picture can't be had.
  Future<Uint8List> load(Uri address) async {
    final cleared = _cleared;
    // Once the learner has logged out, nothing of theirs may stay.
    bool mayKeep() => identical(cleared, _cleared);

    final file = await _file(address);
    final age = await _age(file);
    if (age == null) return _renew(address, file, mayKeep: mayKeep);
    final picture = await file.readAsBytes();
    if (age >= _fresh) _renew(address, file, mayKeep: mayKeep).ignore();
    return picture;
  }

  /// Forgets a picture that turned out to be something else.
  Future<void> delete(Uri address) => _ifItWorks(() async {
    await (await _file(address)).delete();
  });

  Future<void> clear() => _ifItWorks(() async {
    _cleared = Object();
    // Otherwise the next learner sees a picture from memory, and it is never
    // kept for them.
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
    await (await _folder).delete(recursive: true);
  });

  Future<Uint8List> _renew(
    Uri address,
    File file, {
    required bool Function() mayKeep,
  }) async {
    final picture = await _download(address);
    if (mayKeep()) await _keep(file, picture, mayKeep: mayKeep);
    return picture;
  }

  Future<Uint8List> _download(Uri address) async {
    HttpClientRequest? request;

    Future<Uint8List> exchange() async {
      final sent = request = await _client.getUrl(address);
      final response = await sent.close();
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        throw HttpException('${response.statusCode}', uri: address);
      }
      // Such as the sign-in page of a hotel's Wi-Fi.
      if (response.headers.contentType?.primaryType == 'text') {
        await response.drain<void>();
        throw HttpException('Not a picture', uri: address);
      }
      return consolidateHttpClientResponseBytes(response);
    }

    try {
      return await exchange().timeout(_patience);
    } on TimeoutException {
      request?.abort();
      rethrow;
    }
  }

  Future<void> _keep(
    File file,
    Uint8List picture, {
    required bool Function() mayKeep,
  }) => _ifItWorks(() async {
    await file.parent.create(recursive: true);
    // Under another name first, so that half a picture never counts as one.
    final half = await File('${file.path}.half').writeAsBytes(picture);
    // At once, or the learner could log out in between.
    if (mayKeep()) {
      half.renameSync(file.path);
    } else {
      half.deleteSync();
    }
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
