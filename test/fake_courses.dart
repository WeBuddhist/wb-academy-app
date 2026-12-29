import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import 'courses/my_courses.dart';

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

  /// Where the pictures of courses are.
  static const pictures = '/asset-v1:';

  /// Where the courses of [username] are.
  static String path(String? username) =>
      '/api/mobile/v4/users/$username/course_enrollments/';

  /// The course the learner did something in last, or joined last. Null if they
  /// joined none.
  Map<String, Object?>? current;

  late List<Map<String, Object?>> others;

  /// What the server answers instead, if it has trouble.
  int? trouble;

  /// Holds back the answer until it completes.
  Completer<void>? holds;

  /// Holds back the pictures until it completes.
  Completer<void>? holdsPictures;

  /// What every picture is. The logo, if none is given.
  Uint8List? picture;

  /// How often the app asked for the courses.
  int asked = 0;

  /// The pictures the app asked for, in order.
  final picturesAsked = <String>[];

  Future<void> answer(HttpRequest request) async {
    asked++;
    await holds?.future;
    if (trouble case final status?) {
      request.response.statusCode = status;
      return;
    }
    // The real server gives five unless the app says how many it wants.
    final wanted = int.parse(request.uri.queryParameters['page_size'] ?? '5');
    request.response.write(
      jsonEncode({
        'configs': {'iap_configs': <String, Object?>{}},
        'user_timezone': 'Asia/Kolkata',
        'enrollments': {
          'next': null,
          'previous': null,
          'count': others.length,
          'num_pages': (others.length / wanted).ceil(),
          'current_page': 1,
          'start': 0,
          'results': others.take(wanted).toList(),
        },
        // Left out if there is none.
        'primary': ?current,
      }),
    );
  }

  Future<void> answerPicture(HttpRequest request) async {
    picturesAsked.add(request.uri.path);
    await holdsPictures?.future;
    final logo = await rootBundle.load('assets/images/logo.png');
    request.response
      ..headers.contentType = ContentType('image', 'png')
      ..add(picture ?? logo.buffer.asUint8List());
    await request.response.close();
  }
}
