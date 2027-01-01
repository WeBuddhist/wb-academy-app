import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:video_player/video_player.dart';

import '../core/problem.dart';
import '../course/video_source.dart';
import 'file_repository.dart';
import 'playback.dart';
import 'playing_phone.dart';
import 'video_cubit.dart';

/// Plays a video of our own in the phone's own player. That has no buttons.
class FileCubit extends VideoCubit {
  FileCubit(
    this._video, {
    required this._files,
    required this._phone,
    required this._speed,
    required super.start,
    required super.onStop,
  }) {
    _unplugged = _phone.onUnplugged.listen((_) => pause());
  }

  /// For as long as this, the video can stand still before that means something.
  /// When it begins, an iPhone's player can say that it stopped, and still play.
  static const _hitch = Duration(milliseconds: 500);

  final VideoFile _video;
  final FileRepository _files;
  final PlayingPhone _phone;
  late final StreamSubscription<void> _unplugged;

  double _speed;

  VideoPlayerController? _player;

  /// What shows the video. Null while there is none.
  VideoPlayerController? get player => _isReady ? _player : null;
  bool _isReady = false;

  /// Whether the learner wants it to play.
  bool _plays = false;

  /// Where the video goes now. An iPhone takes a moment for that.
  Duration? _goal;

  /// Runs while the video stands still.
  Timer? _still;

  /// Whether the video waits for more of the file.
  bool _isStuck = false;

  @override
  Future<void> open() async {
    _close();
    stay(Doing.opening);
    expectSoon();
    final player = _player = VideoPlayerController.networkUrl(
      _video.address,
      // Otherwise it goes on by itself when the learner comes back to the app.
      videoPlayerOptions: VideoPlayerOptions(allowBackgroundPlayback: true),
    )..addListener(_listen);
    try {
      await player.initialize();
      if (player != _player) return;
      await player.setPlaybackSpeed(_speed);
      Duration? there;
      // The learner can choose another place meanwhile.
      while (player == _player && there != state.position) {
        await player.seekTo(there = state.position);
      }
    } on PlatformException {
      if (player == _player) unawaited(_findProblem());
      return;
    }
    if (player != _player) return;
    _isReady = true;
    play();
  }

  /// Plays on, or from the beginning if the video is at its end.
  void play() {
    if (state.doing == Doing.ended) return seek(Duration.zero);
    _plays = true;
    // Otherwise it plays once it is there.
    if (_goal == null) _run();
  }

  void _run() {
    final player = this.player;
    if (player == null) return;
    _watch();
    unawaited(player.play());
    _tell();
  }

  @override
  void pause() {
    _plays = false;
    unawaited(player?.pause());
    _tell();
  }

  @override
  void seek(Duration position) {
    _plays = true;
    unawaited(move(position));
  }

  /// Goes to [position], and only plays on if it did.
  Future<void> move(Duration position) async {
    final player = this.player;
    final Playback(:doing, :duration, :problem) = state;
    final goal = position < Duration.zero
        ? Duration.zero
        : player != null && position > duration
        ? duration
        : position;
    if (player == null) {
      // It begins there.
      return emit(
        Playback(
          doing: doing,
          position: goal,
          duration: duration,
          problem: problem,
        ),
      );
    }
    _goal = goal;
    _tell();
    await player.seekTo(goal);
    // Unless the learner went on to another place.
    if (_goal != goal) return;
    _goal = null;
    _listen();
    if (_plays && !player.value.isPlaying) _run();
  }

  void setSpeed(double speed) {
    _speed = speed;
    unawaited(_player?.setPlaybackSpeed(speed));
  }

  /// From now on, sees whether the video stands still.
  void _watch() {
    _isStuck = false;
    _still?.cancel();
    _still = Timer.periodic(_hitch, (_) => _standStill());
  }

  void _standStill() {
    final value = player?.value;
    if (value == null || !_plays) return;
    // The phone stopped it, such as for a call. Android would go on after that.
    if (!value.isPlaying && !value.isBuffering && _goal == null) return pause();
    if (_isStuck) return;
    _isStuck = true;
    _tell();
  }

  /// The player says something.
  void _listen() {
    if (_player!.value.hasError) return unawaited(_findProblem());
    if (_hasEnded) _plays = false;
    _tell();
  }

  /// Whether the video is at its end. While it leaves that, the player still says
  /// that it has ended.
  bool get _hasEnded => _goal == null && _player!.value.isCompleted;

  /// Passes on what the player does.
  void _tell() {
    final player = this.player;
    if (player == null || isClosed) return;
    final position = _goal ?? player.value.position;
    if (position != state.position) _watch();
    follow(
      Playback(
        doing: _hasEnded
            ? Doing.ended
            : !_plays
            ? Doing.paused
            : _isStuck
            ? Doing.waiting
            : Doing.playing,
        position: position,
        duration: player.value.duration,
      ),
    );
  }

  /// The player gave up.
  Future<void> _findProblem() async {
    _close();
    stay(Doing.opening);
    expectSoon();
    final problem = await _files.whyNot(_video.address);
    // Unless the learner has tried again meanwhile.
    if (_player == null && state.problem == null) fail(problem);
  }

  @override
  void fail(Problem problem) {
    _close();
    super.fail(problem);
  }

  @override
  void onChange(Change<Playback> change) {
    super.onChange(change);
    final Change(currentState: before, nextState: after) = change;
    if (before.isPlaying != after.isPlaying) _phone.setPlaying(after.isPlaying);
  }

  void _close() {
    fullScreen.value = null;
    final player = _player;
    _player = _goal = null;
    _isReady = _plays = false;
    _still?.cancel();
    player?.removeListener(_listen);
    unawaited(player?.dispose());
  }

  @override
  Future<void> close() {
    if (state.isPlaying) _phone.setPlaying(false);
    _close();
    unawaited(_unplugged.cancel());
    return super.close();
  }
}
