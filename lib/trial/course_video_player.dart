import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import 'course_player.dart';
import 'small_window.dart';

/// Plays MP4 and HLS with Flutter's own video_player package.
class CourseVideoPlayer implements CoursePlayer {
  CourseVideoPlayer() {
    _smallWindow = SmallWindow(
      onOpened: (isOpen) => _show(isInSmallWindow: isOpen),
      onPlay: (play) => play ? this.play() : pause(),
    );
    _clock = Timer.periodic(const Duration(milliseconds: 250), (_) => _tick());
    _lifecycle = AppLifecycleListener(
      // iPhones pause a video by themselves, unless its small window is open.
      onPause: _isIPhone ? null : pause,
    );
  }

  static final _isIPhone = defaultTargetPlatform == TargetPlatform.iOS;

  final _video = ValueNotifier<VideoPlayerController?>(null);
  final _playback = ValueNotifier(const Playback());
  late final Timer _clock;
  late final AppLifecycleListener _lifecycle;
  late final SmallWindow _smallWindow;

  double _speed = 1;
  int? _height;

  /// What the learner wants. The package says a video that waits for the
  /// internet isn't playing.
  bool _shouldPlay = false;

  /// The video that is at its place and was told to play. Before that, it is
  /// still at the start and stands still.
  VideoPlayerController? _opened;

  /// How often in a row the phone was seen doing something else.
  int _timesDifferent = 0;

  /// What the small window was last told.
  Object? _prepared;

  @override
  ValueListenable<Playback> get playback => _playback;

  @override
  Widget get view => ColoredBox(
    color: Colors.black,
    child: ValueListenableBuilder(
      valueListenable: _video,
      builder: (_, video, _) => video == null
          ? const SizedBox.expand()
          : ValueListenableBuilder(
              valueListenable: video,
              builder: (_, value, picture) => Center(
                child: value.isInitialized
                    ? AspectRatio(
                        aspectRatio: value.aspectRatio,
                        child: picture,
                      )
                    : value.hasError
                    ? null
                    : const CircularProgressIndicator(),
              ),
              child: VideoPlayer(video),
            ),
    ),
  );

  void _show({
    Duration? position,
    Duration? duration,
    bool? isInSmallWindow,
    String? problem,
  }) {
    final last = _playback.value;
    _playback.value = Playback(
      position: position ?? last.position,
      duration: duration ?? last.duration,
      isPlaying: _shouldPlay,
      isInSmallWindow: isInSmallWindow ?? last.isInSmallWindow,
      problem: problem ?? last.problem,
    );
  }

  @override
  Future<void> open(Uri address, {required Duration start}) async {
    final options = VideoPlayerOptions(
      // The package would otherwise pause an iPhone's small window, and start
      // the video by itself when the learner comes back.
      allowBackgroundPlayback: true,
    );
    // An iPhone's small window needs the native picture. On Android the package
    // advises against it.
    final viewType = _isIPhone
        ? VideoViewType.platformView
        : VideoViewType.textureView;
    final video = address.isScheme('file')
        ? VideoPlayerController.file(
            File.fromUri(address),
            videoPlayerOptions: options,
            viewType: viewType,
          )
        : VideoPlayerController.networkUrl(
            address,
            videoPlayerOptions: options,
            viewType: viewType,
          );
    final last = _video.value;
    _video.value = video;
    unawaited(last?.dispose());

    _shouldPlay = true;
    _prepared = null;
    _timesDifferent = 0;
    _playback.value = Playback(
      position: start,
      isPlaying: true,
      isInSmallWindow: _playback.value.isInSmallWindow,
    );
    video.addListener(() {
      final problem = video.value.errorDescription;
      if (problem != null) _stopFor(problem, video);
    });
    try {
      await video.setPlaybackSpeed(_speed);
      await video.initialize();
      // The learner may have left, or chosen another source, by now.
      if (_video.value != video) return;
      await video.seekTo(start);
      // Not awaited, because on Android this can take five seconds to answer.
      // By then Android already has the first seconds in its own choice.
      if (_height != null) unawaited(_limitQuality(video));
      if (_video.value != video) return;
      if (_shouldPlay) await video.play();
      _opened = video;
    } on PlatformException catch (error) {
      _stopFor(error.message ?? error.code, video);
    }
  }

  void _stopFor(String problem, VideoPlayerController video) {
    if (_video.value != video) return;
    _shouldPlay = false;
    _show(problem: problem);
    // Else leaving the app would open a small window with nothing in it.
    unawaited(_prepareSmallWindow(video));
  }

  /// The package's own clock stops when the small window's button starts a
  /// video that the app had paused, so ask the phone.
  Future<void> _tick() async {
    final video = _video.value;
    if (video == null || video != _opened) return;
    if (!video.value.isInitialized) return;
    final position = await video.position;
    if (position == null || _video.value != video) return;

    // The phone can play and pause too: a call, headphones, the small window.
    // A single difference can also be a change that is still on its way.
    final VideoPlayerValue(:isPlaying, :isBuffering, :duration) = video.value;
    final isDifferent = isPlaying != _shouldPlay && !isBuffering;
    _timesDifferent = isDifferent ? _timesDifferent + 1 : 0;
    if (_timesDifferent == 2) {
      _shouldPlay = isPlaying;
      // On iPhones the package doesn't notice this, and would undo it.
      if (_isIPhone) unawaited(isPlaying ? video.play() : video.pause());
    }
    _show(
      position: position,
      // The package says one millisecond, or less, for a length it doesn't know.
      duration: duration > const Duration(seconds: 1) ? duration : null,
    );
    await _prepareSmallWindow(video);
  }

  Future<void> _prepareSmallWindow(VideoPlayerController video) async {
    final aspectRatio = video.value.aspectRatio;
    final wanted = (video, _shouldPlay, aspectRatio, _speed);
    if (wanted == _prepared) return;
    final isPrepared = await _smallWindow.prepare(
      address: video.dataSource,
      isPlaying: _shouldPlay,
      aspectRatio: aspectRatio,
      speed: _speed,
    );
    if (isPrepared) _prepared = wanted;
  }

  @override
  Future<void> play() async {
    _shouldPlay = true;
    _show();
    await _video.value?.play();
  }

  @override
  Future<void> pause() async {
    _shouldPlay = false;
    _show();
    await _video.value?.pause();
  }

  @override
  Future<void> seek(Duration position) async {
    _show(position: position);
    await _video.value?.seekTo(position);
  }

  @override
  Future<void> setSpeed(double speed) async {
    _speed = speed;
    await _video.value?.setPlaybackSpeed(speed);
  }

  @override
  Future<void> setQuality(int? height) async {
    _height = height;
    if (_video.value case final video?) await _limitQuality(video);
  }

  Future<void> _limitQuality(VideoPlayerController video) async {
    final height = _height;
    if (height == null) return video.selectVideoTrack(null);
    // An upright video is higher than it is wide, so count its short side.
    int lines(VideoTrack track) => min(track.width ?? 0, track.height ?? 0);
    final tracks =
        (await video.getVideoTracks()).where((it) => lines(it) > 0).toList()
          ..sort((a, b) => lines(b).compareTo(lines(a)));
    if (tracks.isEmpty) return;
    await video.selectVideoTrack(
      tracks.firstWhere(
        (track) => lines(track) <= height,
        orElse: () => tracks.last,
      ),
    );
  }

  @override
  Future<bool> openSmallWindow() => _smallWindow.open();

  @override
  Future<void> dispose() async {
    _clock.cancel();
    _lifecycle.dispose();
    final video = _video.value;
    _video.value = null;
    await _smallWindow.dispose();
    await video?.dispose();
  }
}
