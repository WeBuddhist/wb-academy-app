/// One line of a transcript, and when it is spoken.
class TranscriptLine {
  const TranscriptLine(this.start, this.text);

  final Duration start;
  final String text;
}

/// Reads an SRT file, the format Open edX sends. Lines without words are left
/// out.
List<TranscriptLine> readSrt(String file) => [
  for (final match in _cue.allMatches(file.replaceAll('\r', '')))
    if (_plain(match[5]!) case final text when text.isNotEmpty)
      TranscriptLine(
        Duration(
          hours: int.parse(match[1]!),
          minutes: int.parse(match[2]!),
          seconds: int.parse(match[3]!),
          milliseconds: int.parse(match[4]!.padRight(3, '0')),
        ),
        text,
      ),
];

/// Start, an end we don't need, and the words up to the next numbered cue.
final _cue = RegExp(
  r'(\d+):(\d\d):(\d\d)[,.](\d{1,3}) *-->[^\n]*'
  r'(.*?)(?=\n\s*\d+ *\n *\d+:\d\d:\d\d[,.]|$)',
  dotAll: true,
);

/// Course teams write transcripts with a little HTML in them.
String _plain(String html) => html
    .replaceAll(RegExp('<[^>]*>'), '')
    .replaceAll('&nbsp;', ' ')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&amp;', '&')
    .trim();
