import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';

import 'courses/my_courses.dart';
import 'fake_lms.dart';

/// The name of the course the learner is busy with.
const currentCourse = 'བྱིས་སྒྲུང་ཚད་ལྡན་འབྲི་སྟངས།';

/// A picture for [FakeCourses.picture] that is 36 wide and 12 high. The app has
/// none of that size itself.
final widePicture = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAACQAAAAMCAIAAACFnYiUAAAAG0lEQVR42mOI'
  '0uCiG2IYtWzUslHLRi0bGpYBADsA7EHdu8KVAAAAAElFTkSuQmCC',
);

/// The part of Open edX that knows which courses a learner joined. It begins
/// with what staging answered on 29 December 2026: a course that was begun, and
/// three others.
class FakeCourses {
  FakeCourses() {
    final answer = jsonDecode(myCourses) as Map<String, Object?>;
    current = answer['primary'] as Map<String, Object?>?;
    others = [
      for (final joined in (answer['enrollments'] as Map)['results'] as List)
        joined as Map<String, Object?>,
    ];
  }

  /// What the server says of a course that a learner joined. The dates are as in
  /// `2027-03-05T12:00:00Z`, and [since] is when the learner joined, which the
  /// server always says. Without a start, staff gave it none. [refused] is the
  /// server's code for why it can't be opened, such as `course_not_started`.
  static Map<String, Object?> joined(
    String name, {
    String? start = '2023-09-26T00:00:00Z',
    String? end,
    bool hasCertificate = false,
    String? refused,
    (int done, int total)? progress,
    String since = '2026-12-01T00:00:00Z',
  }) => {
    'created': since,
    'course': {
      'id': 'course-v1:Demo+${Uri.encodeComponent(name)}+2026',
      'name': name,
      'start': start ?? '2030-01-01T00:00:00Z',
      'start_type': start == null ? 'empty' : 'timestamp',
      'start_display': start,
      'end': end,
      'courseware_access': {
        'has_access': refused == null,
        'error_code': refused,
        'user_message': switch (refused) {
          null => null,
          'audit_expired' => accessExpired,
          _ => 'What the server says to anyone',
        },
      },
      'course_image': null,
    },
    'certificate': {
      if (hasCertificate) 'url': 'https://staging.sherab.org/certificates/1',
    },
    'course_progress': {
      'assignments_completed': progress?.$1 ?? 0,
      'total_assignments_count': progress?.$2 ?? 0,
    },
  };

  /// A course that begins in 2099.
  static Map<String, Object?> toBegin(String name) => joined(
    name,
    start: '2099-03-05T12:00:00Z',
    refused: 'course_not_started',
  );

  /// What the server says of a course that the learner could open for some time.
  static const accessExpired = 'Access expired on Dec 1, 2026';

  /// Where the pictures of courses are.
  static const pictures = '/asset-v1:';

  /// Where the courses of [username] are.
  static String path(String? username) =>
      '/api/mobile/v4/users/$username/course_enrollments/';

  /// The course the learner did something in last, or joined last. Null if they
  /// joined none.
  Map<String, Object?>? current;

  /// The rest, with those joined last first.
  late List<Map<String, Object?>> others;

  /// What the server answers instead, if it has trouble.
  int? trouble;

  /// Which requests the server has trouble with, if not all of them. It gets what
  /// the app asks for, such as the `page`.
  bool Function(Map<String, String> asks)? troubleWith;

  /// Holds back the answer until it completes.
  Completer<void>? holds;

  /// Holds back only the second half of the answer until it completes.
  Completer<void>? holdsRest;

  /// Whether the first half of an answer is on its way.
  bool isHalfSent = false;

  /// Holds back the pictures until it completes.
  Completer<void>? holdsPictures;

  /// What every picture is. The logo, if none is given.
  Uint8List? picture;

  /// Holds back only how far the learner is in all the courses.
  Completer<void>? holdsProgress;

  /// How often the app asked for the courses on the Learn tab.
  int asked = 0;

  /// How the app asked for all the courses, in order.
  final askedAll = <Map<String, String>>[];

  /// The pictures the app asked for, in order.
  final picturesAsked = <String>[];

  Future<void> answer(HttpRequest request) async {
    final asks = request.uri.queryParameters;
    // The app sorts them itself, so it never asks for less than all.
    final wantsAll = asks['status'] == 'all';
    final wantsProgress = asks['requested_fields'] == 'course_progress';
    wantsAll ? askedAll.add(asks) : asked++;
    await FakeLms.holdBack(holds);
    if (wantsProgress) await FakeLms.holdBack(holdsProgress);
    if (trouble case final status?) {
      request.response.statusCode = status;
      return;
    }
    if (troubleWith?.call(asks) ?? false) {
      request.response.statusCode = HttpStatus.internalServerError;
      return;
    }
    final joined = [
      for (final one in [...others, if (wantsAll) ?current])
        _inList(one, withProgress: wantsProgress),
    ];
    // The real server gives five unless the app says how many it wants, and
    // never more than fifty.
    final size = min(int.parse(asks['page_size'] ?? '5'), 50);
    final page = int.parse(asks['page'] ?? '1');
    final pages = max(1, (joined.length / size).ceil());
    if (page > pages) {
      request.response.statusCode = HttpStatus.notFound;
      return;
    }
    final text = jsonEncode({
      'configs': {'iap_configs': <String, Object?>{}},
      'user_timezone': 'Asia/Kolkata',
      'enrollments': {
        'next': page < pages
            ? '${request.requestedUri.replace(queryParameters: {...asks, 'page': '${page + 1}'})}'
            : null,
        'previous': null,
        'count': joined.length,
        'num_pages': pages,
        'current_page': page,
        'start': (page - 1) * size,
        'results': joined.skip((page - 1) * size).take(size).toList(),
      },
      // Left out if there is none, and among all the courses.
      if (!wantsAll) 'primary': ?current,
    });
    final half = text.length ~/ 2;
    request.response.write(text.substring(0, half));
    if (holdsRest != null) {
      await request.response.flush();
      isHalfSent = true;
      await FakeLms.holdBack(holdsRest);
    }
    request.response.write(text.substring(half));
  }

  /// What the server says of [joined] in a list. It leaves out what only the
  /// current one has, and how far the learner is unless the app asks for it.
  static Map<String, Object?> _inList(
    Map<String, Object?> joined, {
    required bool withProgress,
  }) => {
    for (final MapEntry(:key, :value) in joined.entries)
      if (!const {
        'course_status',
        'course_progress',
        'course_assignments',
      }.contains(key))
        key: value,
    if (withProgress)
      'course_progress':
          joined['course_progress'] ??
          {'total_assignments_count': 0, 'assignments_completed': 0},
  };

  Future<void> answerPicture(HttpRequest request) async {
    picturesAsked.add(request.uri.path);
    await FakeLms.holdBack(holdsPictures);
    final logo = await rootBundle.load('assets/images/logo.png');
    request.response
      ..headers.contentType = ContentType('image', 'png')
      ..add(picture ?? logo.buffer.asUint8List());
    await request.response.close();
  }
}
