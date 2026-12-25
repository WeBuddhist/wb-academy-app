import 'dart:io';

import 'package:flutter/foundation.dart';

import 'course_player.dart';
import 'kept_videos.dart';
import 'trial_server.dart';
import 'video.dart';

/// What the screens of the video trial share.
class VideoTrial {
  VideoTrial(this.server, {required this.newPlayer, required Directory folder})
    : kept = KeptVideos(folder);

  final TrialServer server;

  /// Makes the player for a source: YouTube needs its own.
  final CoursePlayer Function(VideoSource) newPlayer;
  final KeptVideos kept;

  /// One for each time a video was opened, in order.
  final results = <VideoResult>[];

  /// The videos this app has reported as watched. The list of videos was read
  /// before that, so it doesn't know.
  final reported = <String>{};

  bool isComplete(Video video) =>
      video.isComplete || reported.contains(video.id);

  /// How each download is going, by video. A download goes on when the learner
  /// leaves the list.
  final downloads = ValueNotifier(const <String, Download>{});

  Future<void> download(Video video) async {
    void show(String state, {bool isRunning = true}) => downloads.value = {
      ...downloads.value,
      video.id: (state: state, isRunning: isRunning),
    };

    // Two at once would write to the same file.
    if (downloads.value[video.id]?.isRunning ?? false) return;
    show('Downloading…');
    try {
      await server.download(
        video.downloadable!.address,
        kept.fileOf(video),
        onProgress: (part) => show('Downloading… ${(part * 100).round()}%'),
      );
      downloads.value = {...downloads.value}..remove(video.id);
    } on TrialProblem catch (problem) {
      show(problem.message, isRunning: false);
    }
  }

  /// The results as text, with nothing in it about who the learner is.
  String report() => [
    'Video trial on ${Platform.operatingSystem} '
        '${Platform.operatingSystemVersion}',
    for (final result in results) ...[
      '',
      '${result.video.title}: ${result.status}',
      ...result.events,
    ],
  ].join('\n');
}

typedef Download = ({String state, bool isRunning});

/// What happened when a video was opened.
class VideoResult {
  VideoResult(this.video, {required bool isComplete})
    : status = isComplete ? 'Was already complete' : 'Not watched yet';

  final Video video;

  /// How far the learner is, as testers see it.
  String status;

  /// What the app and the player did, in order.
  final events = <String>[];

  final _sinceOpened = Stopwatch()..start();

  void log(String event) =>
      events.add('  ${_sinceOpened.elapsed.inSeconds}s $event');
}
