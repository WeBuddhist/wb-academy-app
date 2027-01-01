import '../core/video_place.dart';

/// A video that is on YouTube.
class YouTubeVideo {
  const YouTubeVideo(this.id, {required this.transcripts});

  /// Returns null if [json], which the server says about a video, is about one of
  /// our own or one that only the website shows.
  static YouTubeVideo? fromJson(Object? json) {
    if (json case {
      'encoded_videos':
          {'youtube': {'url': final String address}} &&
          final Map<String, Object?> places,
    }) {
      final id = Uri.tryParse(address)?.queryParameters['v'] ?? '';
      // With a file of our own, that is the video. Studio can keep the name of
      // another one on YouTube beside it.
      if (places.length > 1 || !_id.hasMatch(id)) return null;
      return YouTubeVideo(
        id,
        transcripts: switch (json) {
          {'transcripts': final Map<String, Object?> all} => {
            for (final MapEntry(:key, :value) in all.entries)
              if (value is String) key: ?Uri.tryParse(value),
          },
          _ => const {},
        },
      );
    }
    return null;
  }

  static final _id = RegExp(r'^[\w-]{11}$');

  /// Its name on YouTube.
  final String id;

  /// Where its transcript in each language is, such as `zh-HK`. The server also
  /// promises some that it doesn't have.
  final Map<String, Uri> transcripts;

  /// Which video the learner's place is in, if it is in the lesson called
  /// [lesson].
  VideoKey keyIn(String lesson) => (lesson: lesson, video: id);

  /// Its small picture, which YouTube has for each video. It is 320 wide.
  Uri get picture => Uri.https('i.ytimg.com', '/vi/$id/mqdefault.jpg');

  /// Where it is on YouTube's own site.
  Uri get page => Uri.https('www.youtube.com', '/watch', {'v': id});
}
