import 'dart:io';
import 'dart:typed_data';

/// What the server says about the video called [name] in the pretend course.
Map<String, Object?> videoData(
  String name,
  Uri server, {
  bool talkIsAlsoOnYouTube = false,
}) {
  const youTube = {
    'youtube': {
      'url': 'https://www.youtube.com/watch?v=aqz-KE-bpKQ',
      'file_size': 0,
    },
  };
  Map<String, Object?> file(String name) => {
    'url': '$server/media/$name',
    'file_size': 150719,
  };
  Map<String, Object?> data({
    Map<String, Object?> encodings = const {},
    List<String> languages = const [],
  }) => {
    'only_on_web': false,
    'duration': 20.0,
    'transcripts': {
      for (final language in languages)
        language: '$server/transcripts/$name?lang=$language',
    },
    'encoded_videos': encodings,
    'all_sources': <String>[],
  };
  return switch (name) {
    'talk' => data(
      encodings: {
        'desktop_webm': file('talk.webm'),
        'mobile_low': file('talk.mp4'),
        'hls': file('talk.m3u8'),
        if (talkIsAlsoOnYouTube) ...youTube,
      },
      languages: ['en', 'bo'],
    ),
    'chant' => data(encodings: {'fallback': file('talk.mp4')}),
    'interview' => data(encodings: youTube),
    // The server says nothing else about a video like this.
    _ => {'only_on_web': true},
  };
}

/// The transcript in [language], with the oddities real files have: a mark at
/// the start, Windows line ends, an empty line of text, and HTML.
String transcript(String? language) => switch (language) {
  'bo' =>
    '''
1
00:00:00,000 --> 00:00:05,000
བཀྲ་ཤིས་བདེ་ལེགས།

2
00:00:05,000 --> 00:00:20,000
དབུགས་ལ་སེམས་གཏོད་པ།
''',
  _ =>
    '\uFEFF1\n00:00:00,000 --> 00:00:05,000\nWelcome &amp; sit down.\n\n'
            '2\n00:00:05,000 --> 00:00:06,000\n\n\n'
            '3\n00:00:06,000 --> 00:00:12,000\n<i>Breathe in,</i>\nbreathe out.\n\n'
            '4\n00:00:12,000 --> 00:00:20,000\nRest.\n'
        .replaceAll('\n', '\r\n'),
};

/// Sends a video file. Like a real one, sends only the part that is asked for:
/// iPhones refuse to play from a server that can't.
void answerWithMedia(HttpRequest request, Uint8List file) {
  final response = request.response;
  response.headers
    ..set('accept-ranges', 'bytes')
    // So that every request a player makes is seen here.
    ..set('cache-control', 'no-store')
    ..contentType = switch (request.uri.path.split('.').last) {
      'm3u8' => ContentType('application', 'vnd.apple.mpegurl'),
      'ts' => ContentType('video', 'mp2t'),
      _ => ContentType('video', 'mp4'),
    };
  final range = RegExp(r'^bytes=(\d+)-(\d*)$')
      .firstMatch(request.headers.value('range') ?? '');
  var part = file;
  if (range != null) {
    final start = int.parse(range[1]!);
    final last = int.tryParse(range[2]!) ?? file.length - 1;
    if (start >= file.length) {
      response.statusCode = HttpStatus.requestedRangeNotSatisfiable;
      return;
    }
    part = Uint8List.sublistView(
      file,
      start,
      (last + 1).clamp(start, file.length),
    );
    response.statusCode = HttpStatus.partialContent;
    response.headers.set(
      'content-range',
      'bytes $start-${start + part.length - 1}/${file.length}',
    );
  }
  response.contentLength = part.length;
  if (request.method != 'HEAD') response.add(part);
}
