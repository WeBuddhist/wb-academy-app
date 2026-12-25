import 'dart:io';

/// A video lesson, as the server describes it to a mobile app.
class Video {
  const Video._({
    required this.id,
    required this.title,
    required this.isComplete,
    required this.onlyOnWebsite,
    required this.sources,
    required this.transcripts,
  });

  factory Video.fromServer({
    required String id,
    required String title,
    required bool isComplete,
    required Map<dynamic, dynamic> data,
    required Uri server,
  }) {
    final encodings = data['encoded_videos'] as Map? ?? const {};
    return Video._(
      id: id,
      title: title,
      isComplete: isComplete,
      onlyOnWebsite: data['only_on_web'] == true,
      sources: [
        for (final name in VideoSource._bestFirst)
          if (encodings[name] case {'url': final String url}
              when url.isNotEmpty && !url.contains('.webm'))
            VideoSource._(name, server.resolve(url)),
      ],
      transcripts: {
        for (final MapEntry(:key, :value)
            in (data['transcripts'] as Map? ?? const {}).entries)
          key as String: server.resolve(value as String),
      },
    );
  }

  final String id;
  final String title;

  /// Whether the server has stored this video as complete.
  final bool isComplete;

  /// The course team chose not to offer this video to apps.
  final bool onlyOnWebsite;

  /// The ways to play it, best first.
  final List<VideoSource> sources;

  /// Where each language's transcript is.
  final Map<String, Uri> transcripts;

  /// The smallest single file, which is what can be downloaded.
  VideoSource? get downloadable =>
      sources.where((source) => !source.isHls && !source.isYouTube).lastOrNull;
}

class VideoSource {
  const VideoSource._(this.name, this.address);

  VideoSource.onThisPhone(File file) : this._('phone', file.uri);

  /// The server's names. It has a WebM too, which iPhones can't play.
  static const _bestFirst = [
    'hls',
    'desktop_mp4',
    'mobile_high',
    'mobile_low',
    'fallback',
    'youtube',
  ];

  /// The server's name for it, such as `mobile_low`, or `phone` for a download.
  final String name;
  final Uri address;

  bool get isYouTube => name == 'youtube';

  /// A fallback is whatever address the course team typed, so only its ending
  /// tells what it is.
  bool get isHls => name == 'hls' || address.path.endsWith('.m3u8');

  /// The source as testers see it.
  String get label => switch (this) {
    VideoSource(name: 'phone') => 'On this phone',
    VideoSource(isYouTube: true) => 'YouTube',
    VideoSource(name: 'hls') => 'HLS',
    VideoSource(isHls: true) => 'HLS $name',
    _ => 'MP4 $name',
  };
}
