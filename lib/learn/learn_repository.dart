import '../core/server/server_client.dart';
import 'joined_course.dart';
import 'my_courses.dart';
import 'progress.dart';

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

  late final String _forLearn = '$_path?page_size=$_others';

  /// The courses for the Learn tab from the last time the server was asked, or
  /// null if there are none on the phone.
  Future<MyCourses?> kept() async =>
      _readForLearn(await _server.kept(_forLearn));

  /// Asks the server for the courses for the Learn tab. Throws a `Problem` if it
  /// doesn't work.
  Future<MyCourses> newest() =>
      _server.getAndKeep(_forLearn, read: _readForLearn);

  MyCourses? _readForLearn(Object? json) =>
      MyCourses.fromJson(json, server: _server.address);

  /// Every course from the last time the server was asked, those joined last
  /// first. Null if there are none on the phone.
  Future<List<JoinedCourse>?> keptAll() async {
    final pages = await _pages(_all, _keptPage).toList();
    if (pages.isEmpty) return null;
    return _together(pages, await _keptProgress());
  }

  /// Asks the server for every course. Then asks how far the learner is, and gives
  /// all the courses again each time it knows more. Until then, they have what
  /// was true last time.
  ///
  /// Throws a `Problem` if it doesn't work.
  Stream<List<JoinedCourse>> newestAll() async* {
    final progress = await _keptProgress();
    final pages = await _pages(_all, _newestPage).toList();
    yield _together(pages, progress);
    await for (final page in _pages(_allWithProgress, _newestPage)) {
      progress.addAll(_progressOn(page));
      yield _together(pages, progress);
    }
  }

  String _all(int page) => '$_path?status=all&page_size=$_most&page=$page';

  String _allWithProgress(int page) =>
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
      },
    }) {
      return (
        courses: [
          for (final one in joined)
            ?JoinedCourse.fromJson(one, server: _server.address),
        ],
        isLast: next == null || joined.isEmpty,
      );
    }
    return null;
  }

  Future<Map<String, Progress?>> _keptProgress() async => {
    await for (final page in _pages(_allWithProgress, _keptPage))
      ..._progressOn(page),
  };

  static Map<String, Progress?> _progressOn(_Page page) => {
    for (final joined in page.courses) joined.course.id: joined.progress,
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

/// Some of the courses, because the server doesn't give very many at once.
typedef _Page = ({List<JoinedCourse> courses, bool isLast});
