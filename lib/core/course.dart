import 'server/read_json.dart';

/// A course the learner joined.
class Course {
  const Course({
    required this.id,
    required this.name,
    required this.picture,
    required this.starts,
    required this.startsInWords,
    required this.ends,
  });

  /// Returns null if [json] isn't a course that the app can show. [server] is
  /// where it comes from.
  static Course? fromJson(Object? json, {required Uri server}) {
    if (json case {'id': final String id, 'name': final String name}) {
      final picture = textFrom(json['course_image']);
      return Course(
        id: id,
        name: name.trim(),
        picture: picture == null || Uri.tryParse(picture) == null
            ? null
            : server.resolve(picture),
        // Without a start, the server still sends one, far in the future.
        starts: json['start_type'] == 'empty' ? null : dateFrom(json['start']),
        startsInWords: json['start_type'] == 'string'
            ? textFrom(json['start_display'])
            : null,
        ends: dateFrom(json['end']),
      );
    }
    return null;
  }

  final String id;
  final String name;
  final Uri? picture;

  /// Null if staff haven't said when.
  final DateTime? starts;

  /// What staff want to say instead of the date, such as "Spring". [starts] can
  /// then be far in the future too.
  final String? startsInWords;
  final DateTime? ends;
}
