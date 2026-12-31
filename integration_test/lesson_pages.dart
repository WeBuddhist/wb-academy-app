import 'dart:async';
import 'dart:io';

import '../test/fake_accounts.dart';
import '../test/fake_contents.dart';

/// The website of a pretend Open edX, for a phone's real web view: a small page
/// for each text, which talks to the server the way Open edX's own do.
///
/// It is as strict as the real one about who is signed in.
class LessonPages {
  LessonPages(this._accounts);

  final FakeAccounts _accounts;

  /// What the pages asked for, such as `POST publish_completion 200`.
  final asked = <String>[];

  /// The cookies that the server has ended.
  final _ended = <String>{};

  /// Whether the learner reads what is open. Pages that load say it at once.
  bool reads = true;

  /// Holds back what the server says to a learner who read something.
  Completer<void>? holds;

  /// Whether someone waits for that.
  bool isHolding = false;

  /// Ends the sign-in to the website, as the server can at any time.
  void endSession() => _ended.add(_accounts.webSessions.last);

  /// Answers [request] if it comes from a web view.
  Future<bool> answer(HttpRequest request) async {
    final response = request.response;
    switch (request.uri.pathSegments) {
      case ['xblock', final id]:
        response.statusCode = _isSignedIn(request) ? 200 : 404;
        response.headers.contentType = ContentType.html;
        response.write(_isSignedIn(request) ? _page(id) : 'Page not found');
        asked.add('GET page ${response.statusCode}');
      case ['courses', _, 'xblock', final id, 'handler', final handler]:
        if (holds case final holds?) {
          isHolding = true;
          await holds.future;
          isHolding = false;
        }
        response.statusCode = _isSignedIn(request) ? 200 : 403;
        response.write('{"result": "ok"}');
        asked.add('POST $handler ${response.statusCode}');
        if (_isSignedIn(request)) _accounts.contents.complete(_block(id));
      case ['learner-reads']:
        response.write(reads);
      default:
        return false;
    }
    await response.close();
    return true;
  }

  FakeBlock _block(String id) => [
    for (final section in _accounts.contents.sections)
      for (final block in section.all)
        if (_accounts.contents.idOf(block) == id) block,
  ].single;

  /// Whether the web view sent the last cookie, with every character as it was.
  bool _isSignedIn(HttpRequest request) {
    final cookie = _accounts.webSessions.last;
    final sent = request.headers.value('cookie') ?? '';
    return !_ended.contains(cookie) &&
        sent.split('; ').contains(cookie.split('; ').first);
  }

  static String _page(String id) =>
      '''
<!DOCTYPE html>
<html>
<head>
<meta name="viewport" content="width=device-width, initial-scale=1">
<script>
  // Sooner than a real page would, to catch a script that arrives too late.
  (async function read() {
    if (await (await fetch('/learner-reads')).text() !== 'true') {
      return setTimeout(read, 200);
    }
    const request = new XMLHttpRequest();
    request.open('POST', '/courses/course-v1:Demo/xblock/$id/handler/publish_completion');
    request.send('{}');
  })();
</script>
</head>
<body>
<section id="course-content">
  <h2>སྨོན་ལམ།</h2>
  <p>བདེ་གཤེགས་སྙིང་པོས་འགྲོ་ཀུན་ཡོངས་ལ་ཁྱབ། May all beings be well.</p>
</section>
</body>
</html>''';
}
