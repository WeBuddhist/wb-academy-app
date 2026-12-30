import 'dart:math';

import '../core/progress.dart';
import '../core/server/server_client.dart';
import 'joined_course.dart';
import 'my_courses.dart';

/// Knows the courses of the learner called [username].
class LearnRepository {
  LearnRepository(this._server, {required String username})
    : _path =
          '/api/mobile/v4/users/${Uri.encodeComponent(username)}'
          '/course_enrollments/';

  /// How many courses to ask for besides the current one. The server is slow
  /// with many.
  static const _others = 6;

  /// The most courses that the server gives at once.
  static const _most = 50;

  /// How many courses to ask for at once together with how far the learner is,
  /// which takes the server longer.
  static const _mostWithProgress = 10;

  final ServerClient _server;
  final String _path;

  late final String _pathForLearn = '$_path?page_size=$_others';

  /// The courses for the Learn tab from the last time the server was asked, or
  /// null if there are none on the phone.
  Future<MyCourses?> kept() async =>
      _readForLearn(await _server.kept(_pathForLearn));

  /// Asks the server for the courses for the Learn tab. Throws a `Problem` if it
  /// doesn't work.
  Future<MyCourses> newest() =>
      _server.getAndKeep(_pathForLearn, read: _readForLearn);

  MyCourses? _readForLearn(Object? json) =>
      MyCourses.fromJson(json, server: _server.address);

  /// Every course from the last time the server was asked. If it was never asked,
  /// the ones for the Learn tab. Null if there are none on the phone.
  Future<AllCourses?> keptAll() async {
    final pages = await _pages(_pathOfAll, _keptPage).toList();
    if (pages.isEmpty) return _readAllOfMine(await _server.kept(_pathForLearn));
    final progress = {
      await for (final page in _pages(_pathOfAllWithProgress, _keptPage))
        ..._progressOf(page.courses),
    };
    return AllCourses(_together(pages, progress), missing: _missingFrom(pages));
  }

  /// Asks the server for every course. Then asks how far the learner is, and gives
  /// all the courses again each time it knows more. Until then, they have what
  /// was true last time.
  ///
  /// Throws a `Problem` if it doesn't work. It may have given some of the courses
  /// before that, if they are at least as many as the phone had.
  Stream<AllCourses> newestAll() async* {
    final before = (await keptAll())?.known ?? const [];
    final progress = _progressOf(before);
    final pages = <_Page>[];
    await for (final page in _pages(_pathOfAll, _newestPage)) {
      pages.add(page);
      final known = _together(pages, progress);
      if (page.isLast) {
        yield AllCourses(known, missing: 0);
      } else if (known.length >= before.length) {
        yield AllCourses(known, missing: _missingFrom(pages));
      }
    }
    await for (final page in _pages(_pathOfAllWithProgress, _newestPage)) {
      progress.addAll(_progressOf(page.courses));
      yield AllCourses(_together(pages, progress), missing: 0);
    }
  }

  String _pathOfAll(int page) =>
      '$_path?status=all&page_size=$_most&page=$page';

  String _pathOfAllWithProgress(int page) =>
      '$_path?status=all&page_size=$_mostWithProgress&page=$page'
      '&requested_fields=course_progress';

  /// What [get] gives for the [path] of each page, up to the last or the first
  /// that is missing.
  Stream<_Page> _pages(
    String Function(int page) path,
    Future<_Page?> Function(String path) get,
  ) async* {
    for (var number = 1; ; number++) {
      final page = await get(path(number));
      if (page == null) return;
      yield page;
      if (page.isLast) return;
    }
  }

  Future<_Page?> _keptPage(String path) async =>
      _readPage(await _server.kept(path));

  Future<_Page> _newestPage(String path) =>
      _server.getAndKeep(path, read: _readPage);

  _Page? _readPage(Object? json) {
    if (json case {
      'enrollments': {
        'results': final List<Object?> joined,
        'next': final Object? next,
        'count': final int inAll,
      },
    }) {
      return (
        courses: [
          for (final one in joined)
            ?JoinedCourse.fromJson(one, server: _server.address),
        ],
        length: joined.length,
        inAll: inAll,
        isLast: next == null || joined.isEmpty,
      );
    }
    return null;
  }

  /// The courses in the answer for the Learn tab, which has the current one apart
  /// from the others and doesn't count it.
  AllCourses? _readAllOfMine(Object? json) {
    final others = _readPage(json);
    if (others == null) return null;
    final current = JoinedCourse.fromJson(
      (json! as Map)['primary'],
      server: _server.address,
    );
    final longAgo = DateTime(0);
    return AllCourses(
      [...others.courses, ?current]
        ..sort((a, b) => (b.since ?? longAgo).compareTo(a.since ?? longAgo)),
      missing: _missingFrom([others]),
    );
  }

  /// How many courses are on none of [pages]. The first says how many there are,
  /// because it is the newest.
  static int _missingFrom(List<_Page> pages) => pages.fold(
    pages.first.inAll,
    (missing, page) => max(0, missing - page.length),
  );

  static Map<String, Progress?> _progressOf(List<JoinedCourse> courses) => {
    for (final joined in courses) joined.course.id: joined.progress,
  };

  /// The courses on [pages], each with its [progress]. A course is on two of them
  /// if the learner joined another while the app was asking.
  static List<JoinedCourse> _together(
    List<_Page> pages,
    Map<String, Progress?> progress,
  ) => {
    for (final page in pages)
      for (final joined in page.courses)
        joined.course.id: joined.withProgress(progress[joined.course.id]),
  }.values.toList();
}

/// Some of the courses, because the server doesn't give very many at once. The
/// app may not be able to read all of the [length] that are on it.
typedef _Page = ({
  List<JoinedCourse> courses,
  int length,
  int inAll,
  bool isLast,
});
