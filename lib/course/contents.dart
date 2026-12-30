import '../core/progress.dart';
import '../core/server/read_json.dart';

/// What is in a course, in order, and what of it the learner has completed.
class Contents {
  Contents({required this.sections, required this.assignmentsDone});

  /// Returns null if [json] isn't the server's answer about a course.
  static Contents? fromJson(Object? json) {
    if (json case {
      'root': final String course,
      'blocks': final Map<String, Object?> blocks,
    }) {
      return Contents(
        sections: [
          for (final (id, section) in _partsOf(course, blocks))
            Section(
              name: _nameOf(section),
              subsections: [
                for (final (id, subsection) in _partsOf(id, blocks))
                  Subsection._fromJson(id, subsection, blocks),
              ],
            ),
        ],
        assignmentsDone: Progress.fromJson(json['course_progress']),
      );
    }
    return null;
  }

  final List<Section> sections;

  /// How many assignments the learner completed, as the Learn tab counts them.
  /// Null if there are none.
  final Progress? assignmentsDone;

  /// Every unit of the course, in order.
  late final List<Place> places = [
    for (final section in sections)
      for (final subsection in section.subsections)
        for (final unit in subsection.units) Place(section, subsection, unit),
  ];

  /// Every assignment of the course, in order.
  late final List<Subsection> assignments = [
    for (final section in sections)
      for (final subsection in section.subsections)
        if (subsection.assignmentKind != null) subsection,
  ];

  late final List<Video> videos = [
    for (final place in places)
      for (final part in place.unit.everything)
        if (part.type == 'video') Video(part, place),
  ];

  /// Whether the learner completed anything. Until then, not even a unit with
  /// nothing to complete counts, as on the website.
  late final bool _hasBegun = places.any(
    (place) => place.unit.everything.any(
      // The server calls a unit with only a discussion complete by itself.
      (block) => block.parts.isEmpty && block._completion == 1,
    ),
  );

  bool _isDone(Place place) => _hasBegun && place.unit.isComplete;

  /// How many units the learner completed. Null if there are none.
  Progress? get unitsDone => _count(places, _isDone);

  /// Null if there are no videos.
  Progress? get videosDone => _count(videos, (video) => video.isComplete);

  /// The first unit that the learner can open and hasn't completed.
  Place? get nextUnit => places
      .where((place) => !place.subsection.isLocked && !_isDone(place))
      .firstOrNull;

  /// The first video that the learner can open and hasn't watched.
  Video? get nextVideo => videos
      .where((video) => !video.place.subsection.isLocked && !video.isComplete)
      .firstOrNull;

  /// The assignment called [id], or null if the learner can't see it.
  Subsection? assignment(String id) =>
      assignments.where((it) => it.id == id).firstOrNull;

  /// The assignment that is due first of those that the learner can open and
  /// hasn't handed in. Those without a day come last.
  Place? get nextAssignment {
    Subsection? next;
    for (final assignment in assignments) {
      if (assignment.isLocked || assignment.isHandedIn) continue;
      // Not ready yet.
      if (assignment.units.isEmpty) continue;
      if (next == null || assignment._isDueBefore(next)) next = assignment;
    }
    if (next == null) return null;
    final units = places.where((place) => place.subsection == next);
    return units.where((place) => !place.unit.isHandedIn).firstOrNull ??
        units.first;
  }

  /// The unit with the block called [id], or null if it is no longer there.
  Place? whereIs(String id) => places
      .where((place) => place.unit.everything.any((block) => block.id == id))
      .firstOrNull;

  static Progress? _count<T>(List<T> all, bool Function(T) isDone) =>
      all.isEmpty
      ? null
      : Progress(done: all.where(isDone).length, total: all.length);
}

class Section {
  const Section({required this.name, required this.subsections});

  final String name;
  final List<Subsection> subsections;
}

class Subsection {
  const Subsection({
    required this.id,
    required this.name,
    required this.units,
    required this.assignmentKind,
    required this.due,
    required this.isLocked,
  });

  factory Subsection._fromJson(
    String id,
    Map<String, Object?> json,
    Map<String, Object?> blocks,
  ) => Subsection(
    id: id,
    name: _nameOf(json),
    units: [
      for (final (id, unit) in _partsOf(id, blocks))
        Block._fromJson(id, unit, blocks),
    ],
    assignmentKind: json['graded'] == true ? textFrom(json['format']) : null,
    due: dateFrom(json['due']),
    isLocked: switch (json['gated_content']) {
      {'gated': true} => true,
      _ => false,
    },
  );

  final String id;
  final String name;
  final List<Block> units;

  /// What staff call this kind of assignment, such as "Homework". Null if it isn't
  /// one.
  final String? assignmentKind;
  final DateTime? due;

  /// Whether the learner must first complete another one.
  final bool isLocked;

  /// Whether the learner answered everything that counts for their grade.
  bool get isHandedIn => units.isNotEmpty && units.every((it) => it.isHandedIn);

  bool _isDueBefore(Subsection other) => switch ((due, other.due)) {
    (null, _) => false,
    (_, null) => true,
    (final due?, final others?) => due.isBefore(others),
  };
}

/// A unit, or something in one, such as a video or a problem.
class Block {
  const Block({
    required this.id,
    required this.type,
    required this.name,
    required this.parts,
    required this._completion,
    required this._givesPoints,
  });

  factory Block._fromJson(
    String id,
    Map<String, Object?> json,
    Map<String, Object?> blocks,
  ) => Block(
    id: id,
    type: '${json['type']}',
    name: _nameOf(json),
    parts: [
      for (final (id, part) in _partsOf(id, blocks))
        Block._fromJson(id, part, blocks),
    ],
    completion: switch (json['completion']) {
      final num completion => completion,
      _ => null,
    },
    givesPoints: json['has_score'] == true && json['weight'] != 0,
  );

  final String id;
  final String type;
  final String name;
  final List<Block> parts;

  /// From 0 to 1. Null if there is nothing to complete, as with a discussion.
  final num? _completion;
  final bool _givesPoints;

  /// This one, its [parts], and theirs.
  Iterable<Block> get everything => [
    this,
    for (final part in parts) ...part.everything,
  ];

  /// The server's word for a unit isn't enough. It says that one with nothing to
  /// complete isn't complete.
  bool get isComplete =>
      _completion == 1 ||
      (parts.isEmpty
          ? _completion == null
          : parts.every((part) => part.isComplete));

  /// Whether the learner answered everything in it that gives points.
  bool get isHandedIn => parts.isEmpty
      ? !_givesPoints || isComplete
      : parts.every((part) => part.isHandedIn);
}

/// A unit, and where in the course it is.
class Place {
  const Place(this.section, this.subsection, this.unit);

  final Section section;
  final Subsection subsection;
  final Block unit;
}

class Video {
  const Video(this._block, this.place);

  final Block _block;
  final Place place;

  String get name => _block.name;
  bool get isComplete => _block.isComplete;
}

/// The parts of the block called [id], in order.
Iterable<(String, Map<String, Object?>)> _partsOf(
  String id,
  Map<String, Object?> blocks,
) sync* {
  if (blocks[id] case {'descendants': final List<Object?> parts}) {
    for (final part in parts) {
      if (blocks[part] case final Map<String, Object?> block) {
        yield ('$part', block);
      }
    }
  }
}

String _nameOf(Map<String, Object?> json) =>
    textFrom(json['display_name']) ?? '';
