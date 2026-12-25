import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Plays one video at a time. The package that does the work is hidden behind
/// this, so the rest of the app doesn't change if we replace it.
abstract interface class CoursePlayer {
  ValueListenable<Playback> get playback;

  /// The picture. YouTube draws its own controls on it.
  Widget get view;

  /// Plays [address], a web address or a file on this phone, from [start].
  /// Keeps the speed and quality chosen before.
  Future<void> open(Uri address, {required Duration start});

  Future<void> play();

  Future<void> pause();

  Future<void> seek(Duration position);

  Future<void> setSpeed(double speed);

  /// Limits an HLS video to [height] lines, such as 360. Null lets the player
  /// choose by the connection.
  Future<void> setQuality(int? height);

  /// Moves the picture to the phone's small window (picture-in-picture), which
  /// also opens by itself when the learner leaves the app while a video plays.
  /// False if this phone has none, or the learner turned it off.
  Future<bool> openSmallWindow();

  /// Stops the video and its sound for good.
  Future<void> dispose();
}

/// What the player is doing.
class Playback {
  const Playback({
    this.position = Duration.zero,
    this.duration,
    this.isPlaying = false,
    this.isInSmallWindow = false,
    this.problem,
  });

  final Duration position;

  /// Null until the player knows it.
  final Duration? duration;

  /// Whether it plays, or will as soon as the next part has arrived.
  final bool isPlaying;

  final bool isInSmallWindow;

  /// Why the video stopped, if something went wrong.
  final String? problem;
}
