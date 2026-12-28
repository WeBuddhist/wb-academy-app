import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';

import 'sign_in_tokens.dart';

/// Keeps the learner's sign-in in the phone's secure storage.
///
/// If the storage doesn't work, the app does without: the learner then signs
/// in again the next time.
class TokenStore {
  static const _key = 'sign_in';

  final _storage = const FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  Future<void> _last = Future.value();

  Future<SignInTokens?> read() => _inTurn(() async {
    if (await (await _marker).exists()) {
      final kept = await _storage.read(key: _key);
      return kept == null ? null : SignInTokens.fromJson(jsonDecode(kept));
    }
    await _storage.delete(key: _key);
    return null;
  });

  Future<void> write(SignInTokens tokens) => _inTurn(() async {
    await _storage.write(key: _key, value: jsonEncode(tokens));
    await (await _marker).create(recursive: true);
  });

  Future<void> clear() => _inTurn(() async {
    // First, so that the sign-in is gone even if the storage fails.
    final marker = await _marker;
    if (await marker.exists()) await marker.delete();
    await _storage.delete(key: _key);
  });

  /// An iPhone keeps its secure storage when an app is deleted. This file goes
  /// with the app, so without it, what is stored belongs to an earlier install,
  /// perhaps of the phone's previous owner.
  Future<File> get _marker async =>
      File('${(await getApplicationSupportDirectory()).path}/signed_in');

  /// Runs [action] after the ones before it, so that a late renewal can't undo
  /// a log out.
  Future<T?> _inTurn<T>(Future<T?> Function() action) {
    final result = _last.then((_) async {
      try {
        return await action();
      } on PlatformException {
        return null;
      } on IOException {
        return null;
      } on FormatException {
        return null;
      }
    });
    _last = result;
    return result;
  }
}
