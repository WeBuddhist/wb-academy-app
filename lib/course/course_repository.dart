import '../core/course.dart';
import '../core/learner_store.dart';
import '../core/server/read_json.dart';
import '../core/server/server_client.dart';
import '../core/video_place.dart';
import 'contents.dart';
import 'course_standing.dart';
import 'results.dart';

/// Knows what is in a [Course], and how far the learner is.
class CourseRepository {
  CourseRepository(
    this._server,
    this._videoPlaces,
    this._course, {
    required this._username,
  }) : _contentsPath = Uri(
         path: '/api/mobile/v4/course_info/blocks/',
         queryParameters: {
           'course_id': _course.id,
           'username': _username,
           'depth': 'all',
           // Down to what is in a unit.
           'nav_depth': '4',
           // Without the last three, the server leaves out what is locked and
           // exams with a time limit, but counts them.
           'requested_fields':
               'completion,graded,format,due,has_score,weight,'
               'gated_content,show_gated_sections,special_exam_info',
           // Where each video is, and its transcripts.
           'student_view_data': 'video',
         },
       ).toString(),
       _lastDonePath =
           '/api/mobile/v1/users/${Uri.encodeComponent(_username)}'
           '/course_status_info/${Uri.encodeComponent(_course.id)}',
       _resultsPath =
           '/api/course_home/progress/${Uri.encodeComponent(_course.id)}';

  final ServerClient _server;
  final VideoPlaces _videoPlaces;
  final Course _course;
  final String _username;
  final String _contentsPath;
  final String _lastDonePath;
  final String _resultsPath;

  /// What the server said last time, or null if there is nothing on the phone.
  Future<CourseStanding?> kept() async {
    final contents = Contents.fromJson(await _server.kept(_contentsPath));
    final lastDone = _readLastDone(await _server.kept(_lastDonePath));
    // Without the second, the app would tell someone to start who has begun.
    if (contents == null || lastDone == null) return null;
    return CourseStanding(
      contents: contents,
      lastDone: lastDone.id,
      results: await _keptResults(),
      videoPlaces: await _videoPlaces.read(),
    );
  }

  /// Asks the server. Gives the course as soon as its contents are here, with the
  /// results from last time, and again with the newest ones. The server takes
  /// longer for those.
  ///
  /// Throws a `Problem` if it doesn't work.
  Stream<CourseStanding> newest() async* {
    // All at once. If one goes wrong, nobody waits for the others.
    final askedContents = _server.getAndKeep(
      _contentsPath,
      read: Contents.fromJson,
    )..ignore();
    final askedLastDone = _server.getAndKeep(_lastDonePath, read: _readLastDone)
      ..ignore();
    final askedResults = _newestResults()..ignore();
    final before = await _keptResults();
    final contents = await askedContents;
    final lastDone = (await askedLastDone).id;
    final videoPlaces = await _videoPlaces.read();
    CourseStanding withResults(Results? results) => CourseStanding(
      contents: contents,
      lastDone: lastDone,
      results: results,
      videoPlaces: videoPlaces,
    );
    yield withResults(before);
    yield withResults(await askedResults);
  }

  /// Tells the server that the learner completed the block called [id], when it
  /// can't see that for itself. Throws a `Problem` if it doesn't work.
  Future<void> complete(String id) => _server.post(
    '/api/completion/v1/completion-batch',
    json: {
      'username': _username,
      'course_key': _course.id,
      'blocks': {id: 1.0},
    },
  );

  /// Remembers how far the learner is in the video called [id].
  Future<void> keepPlace(VideoKey key, VideoPlace place) =>
      _videoPlaces.write(key, place);

  Future<Results?> _keptResults() async =>
      Results.fromJson(await _server.kept(_resultsPath));

  Future<Results> _newestResults() => _server.getAndKeep(
    _resultsPath,
    read: Results.fromJson,
    // Whoever runs the server can switch that page off for a course. Staff who hide
    // it in Studio don't, and the server still answers.
    ifNotFound: Results.noPage,
  );

  /// The block is null if the learner completed nothing yet.
  static ({String? id})? _readLastDone(Object? json) => switch (json) {
    {'last_visited_block_id': final Object? id} => (id: textFrom(id)),
    _ => null,
  };
}
