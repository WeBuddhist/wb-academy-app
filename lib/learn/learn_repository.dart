import '../core/server/server_client.dart';
import '../core/server/server_connection.dart';
import 'my_courses.dart';

/// Knows the courses of the learner called [username].
class LearnRepository {
  LearnRepository(this._server, {required String username})
    : _path =
          '/api/mobile/v4/users/${Uri.encodeComponent(username)}'
          '/course_enrollments/?page_size=$_others';

  /// How many courses to ask for besides the current one. The server is slow
  /// with many.
  static const _others = 6;

  final ServerClient _server;
  final String _path;

  /// The courses from the last time the server was asked, or null if there are
  /// none on the phone.
  Future<MyCourses?> kept() async => _read(await _server.kept(_path));

  /// Asks the server. Throws a `Problem` if it doesn't work.
  Future<MyCourses> newest() async =>
      _read(await _server.getAndKeep(_path)) ?? (throw ServerFailure.other);

  MyCourses? _read(Object? json) =>
      MyCourses.fromJson(json, server: _server.address);
}
