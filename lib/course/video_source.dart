import '../core/server/read_json.dart';
import '../core/video_place.dart';

/// Where the app plays a video from.
sealed class VideoSource {
  const VideoSource({required this.transcripts});

  /// Returns null if [json], which the server says about a video, is about one
  /// that only the website shows.
  static VideoSource? fromJson(Object? json) {
    if (json case {'encoded_videos': final Map<String, Object?> formats}) {
      final transcripts = switch (json) {
        {'transcripts': final Map<String, Object?> all} => {
          for (final MapEntry(:key, :value) in all.entries)
            if (value is String) key: ?Uri.tryParse(value),
        },
        _ => const <String, Uri>{},
      };
      Uri? addressOf(String format) => switch (formats[format]) {
        {'url': final url} => Uri.tryParse(textFrom(url) ?? ''),
        _ => null,
      };
      // First YouTube, as on the website. Studio can keep some other text as the
      // address of a file beside it.
      final onYouTube = addressOf('youtube')?.queryParameters['v'];
      if (onYouTube != null && YouTubeVideo._id.hasMatch(onYouTube)) {
        return YouTubeVideo(onYouTube, transcripts: transcripts);
      }
      for (final format in VideoFile._formats) {
        if (addressOf(format) case final address? when address.hasAuthority) {
          return VideoFile(address, transcripts: transcripts);
        }
      }
    }
    return null;
  }

  /// Where its transcript in each language is, such as `zh-HK`. The server also
  /// promises some that it doesn't have.
  final Map<String, Uri> transcripts;

  /// Tells it from another video in the same lesson.
  String get _name;

  /// Which video the learner's place is in, if it is in the lesson called
  /// [lesson].
  VideoKey keyIn(String lesson) => (lesson: lesson, video: _name);
}

/// A video on YouTube.
class YouTubeVideo extends VideoSource {
  const YouTubeVideo(this.id, {required super.transcripts});

  static final _id = RegExp(r'^[\w-]{11}$');

  /// Its name on YouTube.
  final String id;

  @override
  String get _name => id;

  /// Its small picture, which YouTube has for each video. It is 320 wide.
  Uri get picture => Uri.https('i.ytimg.com', '/vi/$id/mqdefault.jpg');

  /// Where it is on YouTube's own site.
  Uri get page => Uri.https('www.youtube.com', '/watch', {'v': id});
}

/// A video of our own, which is a file.
class VideoFile extends VideoSource {
  const VideoFile(this.address, {required super.transcripts});

  /// What the server calls its files of a video, the best for a phone first. The
  /// first adapts to the internet. The last is one that the server didn't make.
  static const _formats = [
    'hls',
    'desktop_mp4',
    'mobile_high',
    'mobile_low',
    'fallback',
  ];

  final Uri address;

  @override
  String get _name => '$address';
}
