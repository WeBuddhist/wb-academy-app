import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// What an Android phone should do while a video of our own plays. Flutter's player
/// sees to it only on an iPhone. The native part is `PlayingPlugin.kt`.
class PlayingPhone {
  PlayingPhone() {
    if (!_isNeeded) return;
    _native.setMethodCallHandler((_) async => _unplugged.add(null));
  }

  static const _native = MethodChannel('wb_academy/playing');

  final _unplugged = StreamController<void>.broadcast();

  bool get _isNeeded => defaultTargetPlatform == TargetPlatform.android;

  /// Says when headphones come out while a video plays. Everyone around would
  /// hear it then.
  Stream<void> get onUnplugged => _unplugged.stream;

  /// Keeps the screen on for as long as a video plays.
  void setPlaying(bool isPlaying) {
    if (!_isNeeded) return;
    unawaited(_native.invokeMethod<void>('setPlaying', isPlaying));
  }
}
