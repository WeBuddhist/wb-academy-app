import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../test/fake_accounts.dart';
import '../test/fake_contents.dart';

/// What the learner does on a page. Each is a function in the page itself.
enum Does {
  /// Fills in an answer.
  answer,

  /// Submits it.
  submit,

  /// Writes an essay, which the page saves by itself after a moment. Until then
  /// it warns whoever leaves.
  write,

  /// Marks their own essay. Only then the page asks for their grade, and that
  /// says that the lesson is complete.
  mark,

  /// Votes for a second time, which the page refuses in a window.
  voteAgain,
}

/// The website of a pretend Open edX, for a phone's real web view: a small page
/// for each lesson, which talks to the server the way Open edX's own do.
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

  /// What the learner does next on the page that is open.
  Does? next;

  /// Whether the server fails to grade an answer.
  bool failsToGrade = false;

  /// Holds back what the server says to a learner who read something, or wants
  /// to know their grade.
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
        if (holds case final holds? when handler != 'self_assess') {
          isHolding = true;
          await holds.future;
          isHolding = false;
        }
        response.statusCode = _isSignedIn(request) ? 200 : 403;
        response.write(switch (handler) {
          'save_submission' || 'self_assess' => '{"success": true}',
          'render_grade' => '<div class="is--complete"><b class="grade__value__earned">1</b></div>',
          _ => '{"result": "ok"}',
        });
        asked.add('POST $handler ${response.statusCode}');
        if (_isSignedIn(request) && handler == 'publish_completion') {
          _accounts.contents.complete(_block(id));
        }
      case ['courses', _, 'xblock', final id, 'handler', _, 'problem_check']:
        final status = switch (_isSignedIn(request)) {
          false => 403,
          true when failsToGrade => 500,
          true => 200,
        };
        response.statusCode = status;
        response.write('{"success": "correct"}');
        asked.add('POST problem_check $status');
        if (status == 200) _accounts.contents.complete(_block(id));
      case ['learner']:
        response.write(jsonEncode({'reads': reads, 'does': next?.name}));
        next = null;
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
  function send(handler, onload) {
    const request = new XMLHttpRequest();
    request.open('POST', '/courses/course-v1:Demo/xblock/$id/handler/' + handler);
    request.onload = () => request.status === 200 && onload?.();
    request.send('{}');
  }
  const acts = {
    answer() {
      const field = document.querySelector('input');
      field.value = '42';
      field.dispatchEvent(new Event('input', { bubbles: true }));
    },
    submit() {
      // As Open edX does, this shows the problem anew.
      const field = document.querySelector('input');
      send('xmodule_handler/problem_check', () => (field.defaultValue = field.value));
    },
    write() {
      window.onbeforeunload = () => 'It is not saved yet.';
      setTimeout(() => send('save_submission', () => (window.onbeforeunload = null)), 2000);
    },
    mark: () => send('self_assess', () => send('render_grade')),
    voteAgain: () => alert('You have already voted in this poll.'),
  };
  // Sooner than a real page would, to catch a script that arrives too late.
  let hasRead = false;
  (async function learn() {
    const { reads, does } = await (await fetch('/learner')).json();
    if (reads && !hasRead) {
      hasRead = true;
      send('publish_completion');
    }
    if (does) acts[does]();
    setTimeout(learn, 200);
  })();
</script>
</head>
<body>
<section id="course-content">
  <h2>སྨོན་ལམ།</h2>
  <p>བདེ་གཤེགས་སྙིང་པོས་འགྲོ་ཀུན་ཡོངས་ལ་ཁྱབ། May all beings be well.</p>
  <div data-usage-id="$id">
    <div class="problems-wrapper"><input type="text" value=""></div>
    <div class="step--response"><textarea></textarea></div>
    <input type="file" accept=".png, .pdf" multiple>
  </div>
</section>
</body>
</html>''';
}
