import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../core/settings/app_settings.dart';

/// Something went wrong. [message] is ready to show.
class TrialProblem implements Exception {
  const TrialProblem(this.message);

  final String message;
}

class Course {
  const Course({required this.id, required this.name});

  final String id;
  final String name;
}

class Lesson {
  const Lesson({
    required this.id,
    required this.kind,
    required this.library,
    required this.title,
    required this.page,
    required this.isComplete,
    required this.parts,
  });

  final String id;

  /// Open edX's name for the kind of lesson, such as `html` or `problem`.
  final String kind;

  /// The kind of library this lesson comes from, if any.
  final String? library;
  final String title;
  final Uri page;

  /// Whether the server has stored this lesson as complete.
  final bool isComplete;

  /// The kind as testers see it.
  String get group => library == null ? kind : '$kind, from $library';

  /// This lesson and everything inside it, such as its translations. A request
  /// from any of them belongs to this lesson.
  final Set<String> parts;
}

/// Talks to Open edX for the trial. The sign-in is kept in memory only, so it
/// is gone when the app closes.
class TrialServer {
  TrialServer(this.settings);

  static const _libraries = {'library_content', 'itembank'};
  static const _containers = {
    'course',
    'chapter',
    'sequential',
    'vertical',
    ..._libraries,
  };

  /// Built natively, so not part of this trial.
  static const _native = {'video', 'discussion'};

  final AppSettings settings;
  final _client = HttpClient()..connectionTimeout = const Duration(seconds: 15);

  String _token = '';
  String _refreshToken = '';
  Future<void>? _renewal;

  Future<void> signIn(String username, String password) async {
    final accepted = await _requestToken({
      'grant_type': 'password',
      'client_id': settings.clientId!,
      'username': username,
      'password': password,
    });
    if (!accepted) throw const TrialProblem('Wrong email or password');
  }

  Future<List<Course>> courses() async {
    final enrollments = await _getJson(
      '/api/mobile/v1/users/$_username/course_enrollments/',
    );
    return [
      for (final {'course': {'id': String id, 'name': String name}}
          in enrollments as List)
        Course(id: id, name: name),
    ];
  }

  Future<List<Lesson>> lessons(Course course) async {
    final structure = await _getJson('/api/mobile/v3/course_info/blocks/', {
      'course_id': course.id,
      'username': _username,
      'depth': 'all',
      'requested_fields': 'children,completion',
    });
    final blocks = (structure as Map)['blocks'] as Map;

    List<String> childrenOf(String id) =>
        ((blocks[id] as Map?)?['children'] as List? ?? const []).cast();

    Iterable<String> partsOf(String id) => [
      id,
      ...childrenOf(id).expand(partsOf),
    ];

    Iterable<Lesson> lessonsIn(String id, {String? library}) sync* {
      final block = blocks[id] as Map?;
      if (block == null) return;
      final kind = block['type'] as String;
      final children = childrenOf(id);
      if (_containers.contains(kind) && children.isNotEmpty) {
        yield* children.expand(
          (child) => lessonsIn(
            child,
            library: _libraries.contains(kind) ? kind : library,
          ),
        );
      } else if (!_containers.contains(kind) && !_native.contains(kind)) {
        yield Lesson(
          id: id,
          kind: kind,
          library: library,
          title: block['display_name'] as String? ?? '',
          page: settings.server.resolve(block['student_view_url'] as String),
          isComplete: (block['completion'] as num? ?? 0) >= 1,
          parts: partsOf(id).toSet(),
        );
      }
    }

    return lessonsIn(structure['root'] as String).toList();
  }

  Future<bool> hasCompleted(Course course, Lesson lesson) async =>
      (await lessons(course))
          .any((stored) => stored.id == lesson.id && stored.isComplete);

  /// Signs in to the website with the app's own sign-in, and returns the
  /// session cookie exactly as the server wrote it.
  Future<String> newWebSession() async {
    final answer = await _send('POST', '/oauth2/login/');
    for (final cookie in answer.cookies) {
      // `sessionid`, or `lms_sessionid` on a local Open edX.
      if (cookie.split('=').first.endsWith('sessionid')) return cookie;
    }
    throw TrialProblem('No web sign-in from the server (${answer.status})');
  }

  /// Ends [sessionCookie] on the server only. The phone still has the cookie.
  Future<void> endWebSession(String sessionCookie) => _exchange(
    'GET',
    settings.server.resolve('/logout'),
    headers: {'Cookie': sessionCookie.split(';').first},
  );

  String get _username {
    final claims = base64Url.normalize(_token.split('.')[1]);
    return (jsonDecode(utf8.decode(base64Url.decode(claims)))
            as Map)['preferred_username']
        as String;
  }

  Future<Object?> _getJson(
    String path, [
    Map<String, String> parameters = const {},
  ]) async {
    final answer = await _send('GET', path, parameters);
    if (answer.status != HttpStatus.ok) {
      throw TrialProblem('The server answered ${answer.status}');
    }
    return jsonDecode(answer.body);
  }

  /// Sends a request as the signed-in learner. An expired token is renewed
  /// once, and requests that find it expired together share that renewal.
  Future<_Answer> _send(
    String method,
    String path, [
    Map<String, String> parameters = const {},
  ]) async {
    final address = settings.server
        .resolve(path)
        .replace(queryParameters: parameters.isEmpty ? null : parameters);
    Future<_Answer> attempt() =>
        _exchange(method, address, headers: {'Authorization': 'JWT $_token'});

    final usedToken = _token;
    final answer = await attempt();
    if (answer.status != HttpStatus.unauthorized) return answer;
    if (_token == usedToken) {
      await (_renewal ??= _renewToken().whenComplete(() => _renewal = null));
    }
    return attempt();
  }

  Future<void> _renewToken() async {
    final accepted = await _requestToken({
      'grant_type': 'refresh_token',
      'client_id': settings.clientId!,
      'refresh_token': _refreshToken,
    });
    if (!accepted) {
      throw const TrialProblem('Your sign-in ended. Start the trial again.');
    }
  }

  /// Returns false when the server refuses.
  Future<bool> _requestToken(Map<String, String> form) async {
    final answer = await _exchange(
      'POST',
      settings.server.resolve('/oauth2/access_token'),
      // Lesson pages only accept a sign-in that began with an asymmetric JWT.
      form: {...form, 'token_type': 'jwt', 'asymmetric_jwt': 'true'},
    );
    if (answer.status == HttpStatus.badRequest) {
      final error = (jsonDecode(answer.body) as Map)['error'];
      if (error == 'invalid_grant') return false;
      throw TrialProblem('The server refused this app: $error');
    }
    if (answer.status != HttpStatus.ok) {
      throw TrialProblem('The server answered ${answer.status}');
    }
    final tokens = jsonDecode(answer.body) as Map;
    _token = tokens['access_token'] as String;
    _refreshToken = tokens['refresh_token'] as String;
    return true;
  }

  Future<_Answer> _exchange(
    String method,
    Uri address, {
    Map<String, String> headers = const {},
    Map<String, String>? form,
  }) async {
    try {
      final request = await _client.openUrl(method, address);
      request.followRedirects = false;
      headers.forEach(request.headers.set);
      if (form != null) {
        request.headers.contentType = ContentType(
          'application',
          'x-www-form-urlencoded',
          charset: 'utf-8',
        );
        final body = utf8.encode(Uri(queryParameters: form).query);
        // Without its length, Open edX sees an empty form.
        request.contentLength = body.length;
        request.add(body);
      }
      final response = await request.close();
      return _Answer(
        response.statusCode,
        await utf8.decodeStream(response),
        response.headers['set-cookie'] ?? const [],
      );
    } on IOException {
      throw TrialProblem("Can't reach ${settings.server.host}");
    }
  }
}

class _Answer {
  const _Answer(this.status, this.body, this.cookies);

  final int status;
  final String body;

  /// The cookies as the server wrote them, one per item.
  final List<String> cookies;
}
