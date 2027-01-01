/// How far the learner is in a video.
class VideoPlace {
  const VideoPlace(this.position, this.duration);

  /// Less than this before its end, a video is over. Some end with silence.
  static const _end = Duration(seconds: 3);

  final Duration position;

  /// How long the whole video is.
  final Duration duration;

  /// How much of the video came before, from 0 to 1.
  double get part => duration == Duration.zero
      ? 0
      : (position.inMilliseconds / duration.inMilliseconds).clamp(0, 1);

  /// Where the video goes on. One that is over begins again.
  Duration get start => duration - position < _end ? Duration.zero : position;
}
