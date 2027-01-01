import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

/// A stand-in for the phone's own video player, and for our native part next to
/// it. Tests have neither.
class FakePlayer extends VideoPlayerPlatform {
  FakePlayer._();

  /// Gives the test a phone that has played nothing yet. `useNewPhone` does it.
  static void install() {
    VideoPlayerPlatform.instance = _current = FakePlayer._();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_native, (call) async {
          _current.isHeld = call.arguments as bool;
          return null;
        });
  }

  static const _native = MethodChannel('wb_academy/playing');

  /// The one of the test that runs now.
  static FakePlayer get current => _current;
  static late FakePlayer _current;

  /// Whether the app has an Android phone keep its screen on, and say when
  /// headphones come out.
  bool isHeld = false;

  /// Whether files can be opened. Otherwise the player gives up at once.
  bool works = true;

  /// How long it takes to go to another place in a file.
  Duration toMove = Duration.zero;

  final _files = <FakeFile>[];

  /// The file that is open. Null if there is none any more.
  FakeFile? get file => _files.where((it) => !it._isClosed).lastOrNull;

  /// How many files are open at once.
  int get open => _files.where((it) => !it._isClosed).length;

  /// The learner pulls the headphones out. An iPhone's player stops then, and
  /// Android only tells the app.
  Future<void> unplug() => TestDefaultBinaryMessengerBinding
      .instance
      .defaultBinaryMessenger
      .handlePlatformMessage(
        _native.name,
        _native.codec.encodeMethodCall(const MethodCall('unplugged')),
        (_) {},
      );

  @override
  Future<void> init() async {}

  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async {
    final file = FakeFile._(Uri.parse(options.dataSource.uri!));
    _files.add(file);
    if (!works) scheduleMicrotask(file.fail);
    return _files.length - 1;
  }

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) =>
      _files[playerId]._events.stream;

  @override
  Future<void> dispose(int playerId) async => _files[playerId]._isClosed = true;

  @override
  Future<void> play(int playerId) async => _files[playerId]._run(true);

  @override
  Future<void> pause(int playerId) async => _files[playerId]._run(false);

  @override
  Future<void> seekTo(int playerId, Duration position) async {
    if (toMove > Duration.zero) await Future<void>.delayed(toMove);
    _files[playerId]._goTo(position);
  }

  @override
  Future<Duration> getPosition(int playerId) async => _files[playerId].position;

  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async =>
      _files[playerId]._setSpeed(speed);

  @override
  Future<void> setLooping(int playerId, bool looping) async {}

  @override
  Future<void> setVolume(int playerId, double volume) async {}

  @override
  Future<void> setMixWithOthers(bool mixWithOthers) async {}

  @override
  Future<void> setPreventsDisplaySleepDuringVideoPlayback(
    int playerId,
    bool preventsDisplaySleepDuringVideoPlayback,
  ) async {}

  @override
  Widget buildViewWithOptions(VideoViewOptions options) =>
      const ColoredBox(key: FakeFile.picture, color: Color(0xFF406080));
}

/// A video file in the phone's player. While it plays, it goes on with the clock
/// of the test.
class FakeFile {
  FakeFile._(this.address);

  /// What the player shows of the video.
  static const picture = Key('picture of the file');

  final Uri address;
  final _events = StreamController<VideoEvent>();
  bool _isClosed = false;

  Duration _length = Duration.zero;
  Duration _at = Duration.zero;
  double speed = 1;

  /// Whether the app wants it to play.
  bool plays = false;

  /// Where it was when it last began to play. Null if it never did.
  Duration? began;

  /// Whether the player waits for more of the file.
  bool _isStuck = false;

  DateTime _since = DateTime(0);
  DateTime get _now => TestWidgetsFlutterBinding.instance.clock.now();

  Duration get position {
    if (!plays || _isStuck) return _at;
    final at = _at + (_now.difference(_since)) * speed;
    if (at < _length) return at;
    _at = _length;
    plays = false;
    _say(VideoEventType.completed);
    return _length;
  }

  void _stop() {
    _at = position;
    _since = _now;
  }

  void _run(bool plays) {
    _stop();
    if (plays && !this.plays) began = _at;
    this.plays = plays;
  }

  /// Android says that it loads what is there, each time.
  void _goTo(Duration position) {
    _at = position;
    _since = _now;
    if (defaultTargetPlatform != TargetPlatform.android) return;
    _say(VideoEventType.bufferingStart);
    _say(VideoEventType.bufferingEnd);
  }

  void _setSpeed(double speed) {
    _stop();
    this.speed = speed;
  }

  void _say(VideoEventType type, {bool? isPlaying}) =>
      _events.add(VideoEvent(eventType: type, isPlaying: isPlaying));

  /// The player knows what is in the file, and can begin.
  void arrive({
    Duration length = const Duration(seconds: 100),
    Size size = const Size(1920, 1080),
  }) {
    _length = length;
    _events.add(
      VideoEvent(
        eventType: VideoEventType.initialized,
        duration: length,
        size: size,
      ),
    );
  }

  /// The learner watches up to [position].
  Future<void> playTo(WidgetTester tester, Duration position) =>
      tester.pump((position - this.position) * (1 / speed));

  /// The internet is too slow for it. An Android phone [says] so.
  void stall({bool says = true}) {
    _stop();
    _isStuck = true;
    if (!says) return;
    _say(VideoEventType.bufferingStart);
    _say(VideoEventType.isPlayingStateUpdate, isPlaying: false);
  }

  /// A little more of the file came, which isn't enough to go on.
  void trickle() => _events.add(
    VideoEvent(
      eventType: VideoEventType.bufferingUpdate,
      buffered: [
        DurationRange(_at, _at + _now.difference(_since) * (1 / 1000)),
      ],
    ),
  );

  /// More of the file came.
  void goOn() {
    _stop();
    _isStuck = false;
    _say(VideoEventType.bufferingEnd);
    _say(VideoEventType.isPlayingStateUpdate, isPlaying: true);
  }

  /// The phone stops it, such as for a call.
  void interrupt() {
    _run(false);
    _say(VideoEventType.isPlayingStateUpdate, isPlaying: false);
  }

  /// The player says that it stopped, and plays all the same. An iPhone's does
  /// that now and then when it begins.
  void stumble() {
    _say(VideoEventType.isPlayingStateUpdate, isPlaying: false);
    Timer(
      const Duration(milliseconds: 50),
      () => _say(VideoEventType.isPlayingStateUpdate, isPlaying: true),
    );
  }

  /// It can't be played, or the internet has gone.
  void fail() => _events.addError(
    PlatformException(code: 'VideoError', message: 'For developers only'),
  );
}
