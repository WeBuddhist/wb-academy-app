import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'fake_lesson_pages.dart';
import 'fake_videos.dart';

const courseId = 'course-v1:WBA+T1+2026';

String block(String type, String name) =>
    'block-v1:WBA+T1+2026+type@$type+block@$name';

/// The parts of Open edX that the trials use, for one learner whose
/// password is `correct horse`.
///
/// It is as strict as the real server about sign-ins, so a mistake there shows
/// up here. Screen tests connect to it through `FakeLms`. For real web views it
/// is a small website: run this file, then the trial in the local version.
///
///     dart run test/trial/fake_open_edx.dart
class FakeOpenEdx {
  FakeOpenEdx(this.address, {Future<Uint8List> Function(String name)? media})
    : _media = media ?? _mediaOnThisComputer;

  /// Where the app believes this server is.
  final Uri address;

  /// The forms sent to the sign-in address, in order.
  final tokenRequests = <Map<String, String>>[];

  /// How many web sessions the app asked for.
  int webSessions = 0;

  /// Lessons the server has stored as complete.
  final completed = <String>{};

  /// What lesson pages asked for, such as `POST publish_completion 200`.
  final pageRequests = <String>[];

  /// What lesson pages say their own code saw.
  final heardByPages = <String>[];

  /// Whether the server refuses to renew the app's sign-in.
  bool forgetsLearner = false;

  /// Whether the server refuses this app, whoever the learner is.
  bool refusesApp = false;

  /// Makes the learner submit their answer to the open problem.
  bool learnerSubmits = false;

  bool hasTranscripts = true;
  bool talkIsAlsoOnYouTube = false;

  /// Whether the connection is lost halfway through a file.
  bool breaksOffDownloads = false;

  /// What video players asked for, such as `talk_360p_0.ts`.
  final mediaRequests = <String>[];

  /// The completions the app sent, in order.
  final completionRequests = <Object?>[];

  /// Reads a file of `test/trial/media`.
  final Future<Uint8List> Function(String name) _media;

  static Future<Uint8List> _mediaOnThisComputer(String name) =>
      File('test/trial/media/$name').readAsBytes();

  int _token = 0;
  String _validToken = '';
  String? _session;

  /// Makes the app's current token expire.
  void expireToken() => _validToken = '';

  Future<void> answer(HttpRequest request) async {
    final sent = await utf8.decodeStream(request);
    // Like the real server, sees nothing in a form that doesn't say its length.
    final body = request.contentLength > 0 ? sent : '';
    final path = request.uri.path;
    final response = request.response;
    if (path == '/oauth2/access_token') {
      _answerSignIn(Uri.splitQueryString(body), response);
    } else if (path.startsWith('/xblock/')) {
      _answerLessonPage(request);
    } else if (path.contains('/handler/')) {
      _answerLessonRequest(request);
    } else if (path.startsWith('/media/')) {
      final name = request.uri.pathSegments.last;
      mediaRequests.add(name);
      final file = await _media(name);
      if (breaksOffDownloads) {
        response.contentLength = file.length;
        final socket = await response.detachSocket();
        socket.add(Uint8List.sublistView(file, 0, file.length ~/ 2));
        await socket.flush();
        socket.destroy();
        return;
      }
      answerWithMedia(request, file);
    } else if (path.startsWith('/transcripts/') && hasTranscripts) {
      // Open to all, like the real address.
      response.add(
        utf8.encode(transcript(request.uri.queryParameters['lang'])),
      );
    } else if (path == '/heard') {
      heardByPages.add(request.uri.query);
    } else if (path == '/learner-submits') {
      response.write(learnerSubmits);
    } else if (path == '/logout') {
      if (_sessionOf(request) == _session) _session = null;
    } else if (path.startsWith('/api/') || path == '/oauth2/login/') {
      if (request.headers.value('authorization') == 'JWT $_validToken') {
        _answerApp(request, body);
      } else {
        response.statusCode = HttpStatus.unauthorized;
        response.write('{"error_code": "token_expired"}');
      }
    } else if (path != '/heartbeat') {
      response.statusCode = HttpStatus.notFound;
    }
    await response.close();
  }

  void _answerSignIn(Map<String, String> form, HttpResponse response) {
    tokenRequests.add(form);
    if (form.isEmpty || refusesApp) {
      response.statusCode = HttpStatus.badRequest;
      response.write('{"error": "unsupported_grant_type"}');
      return;
    }
    final accepted = form['grant_type'] == 'password'
        ? form['password'] == 'correct horse'
        : form['refresh_token'] == 'refresh-$_token' && !forgetsLearner;
    if (!accepted) {
      response.statusCode = HttpStatus.badRequest;
      response.write('{"error": "invalid_grant"}');
      return;
    }
    _token++;
    final claims = jsonEncode({'preferred_username': 'tashi', 'n': _token});
    _validToken = 'x.${base64Url.encode(utf8.encode(claims))}.x';
    response.write(
      jsonEncode({
        'access_token': _validToken,
        'refresh_token': 'refresh-$_token',
      }),
    );
  }

  void _answerApp(HttpRequest request, String body) {
    final response = request.response;
    switch ((request.method, request.uri.path)) {
      case ('GET', '/api/mobile/v1/users/tashi/course_enrollments/'):
        response.write(
          jsonEncode([
            {
              'course': {'id': courseId, 'name': 'Meditation'},
            },
          ]),
        );
      case ('GET', '/api/mobile/v3/course_info/blocks/')
          when request.uri.queryParameters['course_id'] == courseId &&
              request.uri.queryParameters['username'] == 'tashi':
        final details = request.uri.queryParameters['student_view_data'];
        response.headers.contentType = ContentType.json;
        response.write(
          jsonEncode({
            'root': 'course',
            'blocks': _blocks(withVideos: details == 'video'),
          }),
        );
      case ('POST', '/oauth2/login/'):
        webSessions++;
        _session = _valueOf(sessionCookie(webSessions));
        response.statusCode = HttpStatus.noContent;
        response.headers
          ..add('set-cookie', 'csrftoken=another; Path=/')
          ..add('set-cookie', 'openedx-language-preference=en; Path=/')
          ..add('set-cookie', sessionCookie(webSessions));
      case ('POST', '/api/completion/v1/completion-batch'):
        final sent = body.isEmpty ? null : jsonDecode(body);
        completionRequests.add(sent);
        if (sent case {
          'username': 'tashi',
          'course_key': courseId,
          'blocks': final Map<String, Object?> blocks,
        }) {
          completed.addAll(blocks.keys);
          response.write('{"detail": "ok"}');
        } else {
          response.statusCode = HttpStatus.badRequest;
        }
      default:
        response.statusCode = HttpStatus.notFound;
    }
  }

  /// A cookie shaped like Open edX's, whose value contains `|` and quotes.
  String sessionCookie(int number) => [
    'sessionid="1|session$number|salt|Sig:x"',
    'Domain=${address.host}',
    'HttpOnly',
    'Path=/',
    address.isScheme('https') ? 'SameSite=None; Secure' : 'SameSite=Lax',
  ].join('; ');

  static String _valueOf(String cookie) =>
      cookie.split(';').first.split('=').skip(1).join('=');

  static Map<String, String> _cookiesOf(HttpRequest request) => {
    for (final header in request.headers['cookie'] ?? const <String>[])
      for (final cookie in header.split('; '))
        cookie.split('=').first: _valueOf(cookie),
  };

  static String? _sessionOf(HttpRequest request) =>
      _cookiesOf(request)['sessionid'];

  /// How the server refuses this request's sign-in: with one status for a page
  /// and another for a request from an open page. Null when it is accepted.
  ({int page, int request})? _refusalOf(HttpRequest request) {
    final session = _sessionOf(request);
    if (session == _session && session != null) return null;
    List<String> partsOf(String? it) =>
        (it ?? '').replaceAll('"', '').split('|');
    final parts = partsOf(session);
    if (session != null && (parts.length != 4 || parts.first != '1')) {
      // Not a session cookie at all. Staging crashes on it.
      return (page: 500, request: 500);
    }
    if (session != null &&
        _session != null &&
        parts[1] == partsOf(_session)[1]) {
      // The right session with a wrong signature.
      return (page: 302, request: 401);
    }
    return (page: 404, request: 403);
  }

  void _answerLessonPage(HttpRequest request) {
    final response = request.response;
    response.headers.contentType = ContentType.html;
    if (_refusalOf(request) case final refusal?) {
      response.statusCode = refusal.page;
      if (refusal.page == HttpStatus.found) {
        // To sign in, on another site.
        response.headers.set(
          'location',
          address.replace(host: 'apps.${address.host}', path: '/authn/login'),
        );
      } else {
        response.write('<h1>Page not found</h1>');
      }
    } else {
      final id = Uri.decodeComponent(request.uri.pathSegments.last);
      if (_cookiesOf(request)['csrftoken'] == null) {
        response.headers.add('set-cookie', 'csrftoken=page; Path=/');
      }
      response.write(
        lessonPage(id, courseId: courseId, isComplete: completed.contains(id)),
      );
    }
    pageRequests.add('GET page ${response.statusCode}');
  }

  void _answerLessonRequest(HttpRequest request) {
    final response = request.response;
    final segments = request.uri.pathSegments;
    final id = segments[3];
    final handler = segments.skip(5).join('/');
    if (_refusalOf(request) case final refusal?) {
      response.statusCode = refusal.request;
      response.write('Unauthenticated');
    } else if (request.headers.value('x-csrftoken') !=
        _cookiesOf(request)['csrftoken']) {
      response.statusCode = HttpStatus.forbidden;
      response.write('CSRF verification failed');
    } else {
      final (:answer, :completes) = answerTo(handler);
      if (completes) completed.add(id);
      response.write(answer);
    }
    pageRequests.add('${request.method} $handler ${response.statusCode}');
  }

  Map<String, Object?> _blocks({bool withVideos = false}) {
    final blocks = <String, Object?>{};
    void add(
      String id,
      String type,
      String name, [
      List<String> children = const [],
    ]) => blocks[id] = {
      'id': id,
      'type': type,
      'display_name': name,
      'student_view_url': '$address/xblock/$id',
      'completion': completed.contains(id) ? 1.0 : 0.0,
      if (withVideos && type == 'video')
        'student_view_data': videoData(
          id.split('@').last,
          address,
          talkIsAlsoOnYouTube: talkIsAlsoOnYouTube,
        ),
      if (children.isNotEmpty) 'children': children,
    };

    add('course', 'course', 'Meditation', ['chapter']);
    add('chapter', 'chapter', 'Week 1', ['sequential']);
    add('sequential', 'sequential', 'Sitting', ['unit']);
    add('unit', 'vertical', 'Unit', [
      block('html', 'intro'),
      block('video', 'talk'),
      block('multilingual_text', 'prayer'),
      block('library_content', 'pool'),
      block('openassessment', 'essay'),
      block('video', 'chant'),
      block('video', 'interview'),
      block('video', 'website'),
    ]);
    add(block('html', 'intro'), 'html', 'Introduction');
    add(block('video', 'talk'), 'video', 'Talk');
    add(block('video', 'chant'), 'video', 'Chant');
    add(block('video', 'interview'), 'video', 'Interview');
    add(block('video', 'website'), 'video', 'Website video');
    add(block('multilingual_text', 'prayer'), 'multilingual_text', 'Prayer', [
      block('html', 'tibetan'),
      block('html', 'english'),
    ]);
    add(block('html', 'tibetan'), 'html', 'Prayer in Tibetan');
    add(block('html', 'english'), 'html', 'Prayer in English');
    add(block('library_content', 'pool'), 'library_content', 'Question pool', [
      block('problem', 'question'),
    ]);
    add(block('problem', 'question'), 'problem', 'Question');
    add(block('openassessment', 'essay'), 'openassessment', 'Essay');
    return blocks;
  }
}

/// Runs the pretend Open edX where the local version of the app looks for one.
Future<void> main() async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 8000);
  final openEdx = FakeOpenEdx(Uri.parse('http://local.openedx.io:8000'));
  stdout.writeln('Ready. Any email, with the password: correct horse');
  await for (final request in server) {
    stdout.writeln('${request.method} ${request.uri}');
    await openEdx.answer(request);
  }
}
