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
            if ([
                  for (final (id, subsection) in _partsOf(id, blocks))
                    Subsection._fromJson(id, subsection, blocks),
                ]
                case final subsections when subsections.isNotEmpty)
              Section(id: id, name: _nameOf(section), subsections: subsections),
        ],
        assignmentsDone: Progress.fromJson(json['course_progress']),
      );
    }
    return null;
  }

  /// Those that have something the learner can see.
  final List<Section> sections;

  /// How many assignments the learner completed, as the Learn tab counts them.
  /// Null if there are none.
  final Progress? assignmentsDone;

  /// Every subsection of the course, in order.
  late final List<PlacedSubsection> subsections = [
    for (final section in sections)
      for (final subsection in section.subsections)
        (section: section, subsection: subsection),
  ];

  /// Every unit of the course, in order.
  late final List<Place> places = [
    for (final (:section, :subsection) in subsections)
      for (final unit in subsection.units) Place(section, subsection, unit),
  ];

  /// Every assignment of the course, in order.
  late final List<Subsection> assignments = [
    for (final (section: _, :subsection) in subsections)
      if (subsection.isAssignment) subsection,
  ];

  /// The same, by what staff call them, such as "Homework", and where each is.
  late final Map<String, List<PlacedSubsection>> assignmentsByKind = _byKind();

  Map<String, List<PlacedSubsection>> _byKind() {
    final kinds = <String, List<PlacedSubsection>>{};
    for (final it in subsections) {
      if (it.subsection.assignmentKind case final kind?) {
        (kinds[kind] ??= []).add(it);
      }
    }
    return kinds;
  }

  late final List<Video> videos = [
    for (final place in places)
      for (final part in place.unit.everything)
        if (part.isVideo) Video(part, place),
  ];

  /// Null if there are no videos.
  Progress? get videosDone => Progress.of(videos, (it) => it.isComplete);

  /// The first video that the learner can open and hasn't watched.
  Video? get nextVideo => videos
      .where((video) => !video.place.subsection.isLocked && !video.isComplete)
      .firstOrNull;

  /// The subsection called [id], or null if the learner can't see it.
  PlacedSubsection? subsection(String id) =>
      subsections.where((it) => it.subsection.id == id).firstOrNull;

  /// The assignment called [id], or null if the learner can't see it.
  Subsection? assignment(String id) =>
      assignments.where((it) => it.id == id).firstOrNull;

  /// The assignment that is due first of those that the learner can open and
  /// hasn't handed in. Those without a day come last.
  Place? get nextAssignment {
    Place? next;
    for (final (:section, :subsection) in subsections) {
      if (!subsection.isAssignment || subsection.isLocked) continue;
      final unit = subsection.nextToHandIn;
      if (unit == null) continue;
      if (next == null || subsection._isDueBefore(next.subsection)) {
        next = Place(section, subsection, unit);
      }
    }
    return next;
  }

  /// The unit with the block called [id], or null if it is no longer there.
  Place? whereIs(String id) => places
      .where((place) => place.unit.everything.any((block) => block.id == id))
      .firstOrNull;
}

class Section {
  const Section({
    required this.id,
    required this.name,
    required this.subsections,
  });

  final String id;
  final String name;
  final List<Subsection> subsections;
}

/// A subsection, and the section that it is in.
typedef PlacedSubsection = ({Section section, Subsection subsection});

class Subsection {
  const Subsection({
    required this.id,
    required this.name,
    required this.units,
    required this.assignmentKind,
    required this.due,
    required this.isLocked,
    required this.prerequisite,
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
    prerequisite: switch (json['gated_content']) {
      {
        'prereq_id': final String id,
        'prereq_section_name': final String name,
      } =>
        (id: id, name: name),
      _ => null,
    },
  );

  final String id;
  final String name;
  final List<Block> units;

  /// What staff call this kind of assignment, such as "Homework". Null if it isn't
  /// one.
  final String? assignmentKind;
  bool get isAssignment => assignmentKind != null;
  final DateTime? due;

  /// Whether the learner must first complete another one.
  final bool isLocked;

  /// That other one. Null if the server doesn't say which it is.
  final ({String id, String name})? prerequisite;

  /// Whether there is nothing in its units yet.
  bool get isEmpty => units.every((it) => it.parts.isEmpty);

  /// Whether the learner answered everything that counts for their grade.
  bool get isHandedIn => units.isNotEmpty && units.every((it) => it.isHandedIn);

  /// The first unit with something that the learner can still hand in. Null if
  /// there is nothing left, or nothing yet.
  Block? get nextToHandIn =>
      units.where((it) => it.parts.isNotEmpty && !it.isHandedIn).firstOrNull;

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

  bool get isVideo => type == 'video';
  bool get hasVideo => everything.any((it) => it.isVideo);
  bool get hasDiscussion => everything.any((it) => it.type == 'discussion');

  /// Whether there are problems in it that give points.
  bool get givesPoints => everything.any((it) => it._givesPoints);

  /// The server's word for a unit isn't enough. It says that one with nothing to
  /// complete isn't complete.
  bool get isComplete =>
      _completion == 1 ||
      (parts.isEmpty
          ? _completion == null
          : parts.every((part) => part.isComplete));

  /// Whether the learner answered everything in it that gives points. The server
  /// says no of a unit with nothing in it, which can still be to come.
  bool get isHandedIn => parts.isEmpty
      ? type != 'vertical' && (!_givesPoints || isComplete)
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
