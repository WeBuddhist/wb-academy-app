import 'dart:convert';
import 'dart:io';

import 'video.dart';

/// What the trial keeps on the phone: how far each video got, and downloads.
///
/// Only file names are stored, not where they are. An iPhone moves the app's
/// folder with every update.
class KeptVideos {
  KeptVideos(this._folder) {
    if (_index.existsSync()) {
      _positions.addAll(
        (jsonDecode(_index.readAsStringSync()) as Map).cast<String, int>(),
      );
    }
  }

  final Directory _folder;
  late final _index = File('${_folder.path}/positions.json');

  /// In milliseconds, by video.
  final _positions = <String, int>{};

  Duration positionOf(Video video) =>
      Duration(milliseconds: _positions[video.id] ?? 0);

  void keepPosition(Video video, Duration position) {
    _positions[video.id] = position.inMilliseconds;
    _index.writeAsStringSync(jsonEncode(_positions));
  }

  /// Where the download of [video] is, or will be.
  ///
  /// The whole ID is in the name: a course that is run again has videos whose
  /// IDs end the same.
  File fileOf(Video video) =>
      File('${_folder.path}/${video.id.replaceAll(RegExp(r'\W+'), '_')}.mp4');

  /// The downloaded copy of [video], if there is one.
  VideoSource? downloadOf(Video video) {
    final file = fileOf(video);
    return file.existsSync() ? VideoSource.onThisPhone(file) : null;
  }
}
