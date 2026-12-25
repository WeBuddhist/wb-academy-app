import 'package:flutter/services.dart';

/// The phone's small window (picture-in-picture), which video_player doesn't
/// have. The native part is SmallWindowPlugin.kt, and SmallWindowPlugin in
/// AppDelegate.swift.
///
/// A phone has one small window, so only the newest [SmallWindow] is heard. An
/// old lesson that closes late can't take it away from a new one.
class SmallWindow {
  SmallWindow({required this.onOpened, required this.onPlay}) {
    _newest = this;
    _phone.setMethodCallHandler(_hear);
  }

  static const _phone = MethodChannel('wb_academy/small_window');
  static SmallWindow? _newest;

  /// The window opened, or closed.
  final ValueChanged<bool> onOpened;

  /// The learner pressed play, or pause, in Android's window. An iPhone's
  /// window works the player by itself.
  final ValueChanged<bool> onPlay;

  static Future<void> _hear(MethodCall call) async {
    final value = call.arguments as bool;
    switch (call.method) {
      case 'opened':
        _newest?.onOpened(value);
      case 'play':
        _newest?.onPlay(value);
    }
  }

  /// Tells the phone what it needs, so that the window can also open by itself
  /// when the learner leaves the app. False if the picture isn't on the screen
  /// yet: then ask again.
  Future<bool> prepare({
    required String address,
    required bool isPlaying,
    required double aspectRatio,
    required double speed,
  }) async {
    if (_newest != this) return true;
    return await _phone.invokeMethod<bool>('prepare', {
          'address': address,
          'isPlaying': isPlaying,
          'aspectRatio': aspectRatio,
          'speed': speed,
        }) ??
        false;
  }

  Future<bool> open() async =>
      _newest == this && (await _phone.invokeMethod<bool>('open') ?? false);

  /// Closes the window, and keeps it from opening again.
  Future<void> dispose() async {
    if (_newest != this) return;
    _newest = null;
    await _phone.invokeMethod<void>('close');
  }
}
