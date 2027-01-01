import '../core/problem.dart';
import '../core/server/server_connection.dart';
import '../core/video_place.dart';
import '../l10n/texts.dart';

/// What a video is doing.
enum Doing {
  /// Its player isn't there yet.
  opening,
  playing,

  /// It waits for the internet, and goes on by itself.
  waiting,
  paused,
  ended,
}

/// How far a video is. Its player says so several times a second.
class Playback {
  const Playback({
    this.doing = Doing.opening,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.problem,
  });

  final Doing doing;

  /// Whether it goes on, or would if the internet were faster.
  bool get isPlaying => doing == Doing.playing || doing == Doing.waiting;

  final Duration position;

  /// How long the whole video is, or zero until the player knows.
  final Duration duration;

  /// Why it doesn't play.
  final Problem? problem;

  /// Null until the player knows how long the video is.
  VideoPlace? get place =>
      duration > Duration.zero ? VideoPlace(position, duration) : null;

  /// Whether the learner is so far that the video counts as watched, as in the
  /// apps before this one.
  bool get isWatched => (place?.part ?? 0) > 0.8;
}

/// Why a video doesn't play, if the internet works.
enum VideoProblem implements Problem {
  /// It was removed from YouTube, or its owner allows it only there.
  notAllowed,
  other;

  /// The problem with the name that the script in the page gives it.
  static Problem named(String name) => switch (name) {
    'offline' => ServerFailure.offline,
    'notAllowed' => notAllowed,
    _ => other,
  };

  @override
  String explain(Texts texts) => texts.courseVideoNotPlayable;
}
