import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/problem.dart';
import '../core/server/server_connection.dart';
import '../core/video_place.dart';
import 'playback.dart';

/// What to show in full screen. [isUpright] says whether the video is higher than
/// wide, and [end] goes back to the page.
typedef FullScreenVideo = ({Widget video, bool isUpright, VoidCallback end});

/// Plays a video. It starts by itself, and stops when the learner leaves the app
/// or this closes.
abstract class VideoCubit extends Cubit<Playback> {
  /// Calls [_onStop] with where the learner is when the video stops.
  VideoCubit({required Duration start, required this._onStop})
    : super(Playback(position: start)) {
    _lifecycle = AppLifecycleListener(
      onHide: () {
        _isAway = true;
        // The phone may end the app before the player can answer.
        _keepPlace();
        pause();
        if (state.isPlaying) stay(Doing.paused);
      },
      onShow: () => _isAway = false,
    );
  }

  /// How long the player, or the internet, can take before the app says that the
  /// video doesn't play.
  static const _patience = Duration(seconds: 20);

  final void Function(VideoPlace place) _onStop;
  late final AppLifecycleListener _lifecycle;

  /// What fills the screen now. An iPhone does that by itself with a video from
  /// YouTube. Android can say that it is over after this closed.
  final fullScreen = ValueNotifier<FullScreenVideo?>(null);

  /// Whether the learner is in another app.
  @protected
  bool get isAway => _isAway;
  bool _isAway = false;

  /// Runs while the video doesn't go on.
  Timer? _waiting;

  /// Opens the video, or tries again. It starts by itself.
  Future<void> open();

  void pause();

  /// Goes to [position], and plays from there.
  void seek(Duration position);

  /// The player has to do something soon. Otherwise the internet must be to blame.
  @protected
  void expectSoon() {
    _waiting?.cancel();
    _waiting = Timer(_patience, () => fail(ServerFailure.offline));
  }

  /// The player did something.
  @protected
  void expectNothing() => _waiting?.cancel();

  /// The player says how far it is.
  @protected
  void follow(Playback playback) {
    final hasWaited = state.doing == Doing.waiting;
    emit(playback);
    if (playback.doing != Doing.waiting) {
      expectNothing();
    } else if (!hasWaited) {
      expectSoon();
    }
    if (!playback.isPlaying) _keepPlace();
    // It can have taken longer to begin than the learner stayed.
    if (playback.isPlaying && _isAway) pause();
  }

  /// Changes what the video does, in the same place.
  @protected
  void stay(Doing doing, {Problem? problem}) => emit(
    Playback(
      doing: doing,
      position: state.position,
      duration: state.duration,
      problem: problem,
    ),
  );

  @protected
  void fail(Problem problem) {
    expectNothing();
    if (!isClosed) stay(Doing.paused, problem: problem);
  }

  void _keepPlace() {
    if (state.place case final place?) _onStop(place);
  }

  @override
  Future<void> close() {
    _keepPlace();
    expectNothing();
    _lifecycle.dispose();
    return super.close();
  }
}
