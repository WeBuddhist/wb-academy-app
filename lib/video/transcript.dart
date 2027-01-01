import 'dart:convert';

/// What is said at one place in a video.
class TranscriptLine {
  const TranscriptLine(this.start, this.text);

  final Duration start;
  final String text;
}

/// Reads a transcript in the form that Open edX sends, SRT. Leaves out what has
/// no words or no time.
List<TranscriptLine> readTranscript(String file) {
  final lines = <TranscriptLine>[];
  Duration? start;
  final words = <String>[];
  void end() {
    final text = _plain(words.join(' '));
    if (start case final start? when text.isNotEmpty) {
      lines.add(TranscriptLine(start, text));
    }
    words.clear();
  }

  for (final row in const LineSplitter().convert(file)) {
    if (_times.firstMatch(row) case final times?) {
      // The row above is the number of this line.
      if (words.isNotEmpty) words.removeLast();
      end();
      start = Duration(
        hours: int.parse(times[1]!),
        minutes: int.parse(times[2]!),
        seconds: int.parse(times[3]!),
        milliseconds: int.parse(times[4]!.padRight(3, '0')),
      );
    } else {
      words.add(row);
    }
  }
  end();
  return lines;
}

/// When a line begins. When it ends doesn't matter to us.
final _times = RegExp(r'^\s*(\d+):(\d\d):(\d\d)[,.](\d{1,3})\s*-->');

/// Without the HTML that some have in them, and on one row.
String _plain(String html) => html
    .replaceAll(RegExp('<[^>]*>'), '')
    .replaceAll('&nbsp;', ' ')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&amp;', '&')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();
