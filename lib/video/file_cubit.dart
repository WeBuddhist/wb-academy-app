import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:video_player/video_player.dart';

import '../core/problem.dart';
import '../core/server/server_client.dart';
import '../core/server/server_connection.dart';
import '../course/video_source.dart';
import 'playback.dart';
import 'playing_phone.dart';
import 'video_cubit.dart';

/// Plays a video of our own in the phone's own player. That has no buttons.
class FileCubit extends VideoCubit {
  FileCubit(
    this._video, {
    required this._server,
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
  final ServerClient _server;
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
      await player.seekTo(state.position);
      await player.setPlaybackSpeed(_speed);
    } on PlatformException {
      if (player == _player) unawaited(_findProblem());
      return;
    }
    if (player != _player) return;
    _isReady = true;
    play();
  }

  /// Plays on, or from the beginning if the video is at its end.
  void play() =>
      player?.value.isCompleted ?? false ? seek(Duration.zero) : _run();

  void _run() {
    final player = this.player;
    if (player == null) return;
    _plays = true;
    _moved();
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
  void seek(Duration position) => unawaited(() async {
    await move(position);
    // Not before it moved. Until then, the player still says that it has ended.
    _run();
  }());

  /// Goes to [position], and only plays on if it did.
  Future<void> move(Duration position) async {
    final player = this.player;
    final Playback(:doing, :duration) = state;
    final goal = position < Duration.zero
        ? Duration.zero
        : player != null && position > duration
        ? duration
        : position;
    if (player == null) {
      // It begins there.
      return emit(Playback(doing: doing, position: goal, duration: duration));
    }
    _goal = goal;
    _tell();
    await player.seekTo(goal);
    if (_goal == goal) _goal = null;
  }

  void setSpeed(double speed) {
    _speed = speed;
    unawaited(_player?.setPlaybackSpeed(speed));
  }

  /// The video goes on.
  void _moved() {
    _isStuck = false;
    _still?.cancel();
    _still = Timer.periodic(_hitch, (_) => _standStill());
  }

  void _standStill() {
    final value = player?.value;
    if (value == null || !_plays) return;
    // The phone stopped it, such as for a call. Android would go on after that.
    if (!value.isPlaying && !value.isBuffering) return pause();
    if (_isStuck) return;
    _isStuck = true;
    _tell();
  }

  /// The player says something.
  void _listen() {
    final value = _player!.value;
    if (value.hasError) return unawaited(_findProblem());
    if (value.isCompleted) _plays = false;
    _tell();
  }

  /// Passes on what the player does.
  void _tell() {
    final player = this.player;
    if (player == null || isClosed) return;
    final VideoPlayerValue(:isCompleted, :duration, position: at) =
        player.value;
    final position = _goal ?? at;
    if (position != state.position) _moved();
    follow(
      Playback(
        doing: isCompleted
            ? Doing.ended
            : !_plays
            ? Doing.paused
            : _isStuck
            ? Doing.waiting
            : Doing.playing,
        position: position,
        duration: duration,
      ),
    );
  }

  /// The player gave up. It doesn't say whether the file or the internet is to
  /// blame.
  Future<void> _findProblem() async {
    _close();
    stay(Doing.opening);
    expectSoon();
    Problem problem = VideoProblem.other;
    try {
      await _server.sendAsVisitor('HEAD', '${_video.address}');
    } on ServerFailure catch (failure) {
      problem = failure;
    }
    // Unless the learner has tried again meanwhile.
    if (_player == null && state.problem == null) fail(problem);
  }

  @override
  void fail(Problem problem) {
    _close();
    fullScreen.value = null;
    super.fail(problem);
  }

  @override
  void onChange(Change<Playback> change) {
    super.onChange(change);
    final Change(currentState: before, nextState: after) = change;
    if (before.isPlaying != after.isPlaying) _phone.setPlaying(after.isPlaying);
  }

  void _close() {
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
