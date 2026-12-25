import 'package:flutter/widgets.dart';
import 'package:wb_academy/trial/course_player.dart';
import 'package:wb_academy/trial/video.dart';

/// A stand-in for the phone's video player. It plays nothing: a test sees what
/// the app asked for, and says how far the video is.
class FakePlayer implements CoursePlayer {
  FakePlayer(this.source);

  /// The source it was made for.
  final VideoSource source;

  /// Everything the app asked for, in order.
  final calls = <String>[];

  @override
  final ValueNotifier<Playback> playback = ValueNotifier(const Playback());

  static const length = Duration(seconds: 20);

  /// The video gets to [seconds] of its 20.
  void reach(double seconds) => playback.value = Playback(
    position: Duration(milliseconds: (seconds * 1000).round()),
    duration: length,
    isPlaying: true,
  );

  /// The video stops, because of [problem].
  void fail(String problem) => playback.value = Playback(
    position: playback.value.position,
    duration: length,
    problem: problem,
  );

  /// The video moves to the phone's small window, or back.
  void showInSmallWindow(bool isSmall) => playback.value = Playback(
    position: playback.value.position,
    duration: length,
    isPlaying: true,
    isInSmallWindow: isSmall,
  );

  /// Whether this phone has a small window, and allows it.
  bool hasSmallWindow = true;

  @override
  Widget get view => const SizedBox.expand(key: picture);

  static const picture = Key('picture');

  @override
  Future<void> open(Uri address, {required Duration start}) async {
    calls.add('open $address at ${start.inSeconds}');
    // Like a real player, it doesn't know a new video yet.
    playback.value = Playback(position: start, isPlaying: true);
  }

  @override
  Future<void> play() async => calls.add('play');

  @override
  Future<void> pause() async => calls.add('pause');

  @override
  Future<void> seek(Duration position) async =>
      calls.add('seek ${position.inSeconds}');

  @override
  Future<void> setSpeed(double speed) async => calls.add('speed $speed');

  @override
  Future<void> setQuality(int? height) async => calls.add('quality $height');

  @override
  Future<bool> openSmallWindow() async {
    calls.add('small window');
    return hasSmallWindow;
  }

  @override
  Future<void> dispose() async => calls.add('dispose');
}
