import '../core/progress.dart';
import '../core/server/read_json.dart';
import '../core/video_place.dart';
import 'video_source.dart';

/// What is in a course, in order, and what of it the learner has completed.
class Contents {
  Contents._(
    this._answer,
    this._blocks, {
    required this.sections,
    required this.assignmentsDone,
  });

  /// Returns null if [json] isn't the server's answer about a course.
  static Contents? fromJson(Object? json) {
    if (json
        case final Map<String, Object?> answer &&
            {
              'root': final String course,
              'blocks': final Map<String, Object?> blocks,
            }) {
      return Contents._(
        answer,
        blocks,
        sections: [
          for (final (id, section) in _partsOf(course, blocks))
            if ([
                  for (final (id, subsection) in _partsOf(id, blocks))
                    Subsection._fromJson(id, subsection, blocks),
                ]
                case final subsections when subsections.isNotEmpty)
              Section(id: id, name: _nameOf(section), subsections: subsections),
        ],
        assignmentsDone: Progress.fromJson(answer['course_progress']),
      );
    }
    return null;
  }

  /// What the server answered, and the blocks in it by their id.
  final Map<String, Object?> _answer;
  final Map<String, Object?> _blocks;

  /// The same, once the learner completed the block called [id]. Null if it
  /// isn't here, or if the server said so already.
  Contents? withCompleted(String id) => switch (_blocks[id]) {
    {'completion': 1} => null,
    final Map<String, Object?> block => Contents.fromJson({
      ..._answer,
      'blocks': {
        ..._blocks,
        id: {...block, 'completion': 1},
      },
    }),
    _ => null,
  };

  /// Whether the learner completed the block called [id].
  bool isCompleted(String id) => switch (_blocks[id]) {
    {'completion': 1} => true,
    _ => false,
  };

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
        if (part.isVideo) Video(part, place.at(part.id)),
  ];

  /// Those that the app can show.
  late final List<Video> openVideos = [
    for (final video in videos)
      if (video.isOpen) video,
  ];

  /// Null if there are no videos.
  Progress? get videosDone => Progress.of(videos, (it) => it.isComplete);

  /// The first video that the app can show and the learner hasn't watched.
  Video? get nextVideo =>
      openVideos.where((video) => !video.isComplete).firstOrNull;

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

  /// Whether there is something that the learner must first open by completing
  /// something else.
  bool get isAnyLocked => subsections.any((it) => it.subsection.isLocked);

  /// Whether that is so of the subsection called [id].
  bool isLocked(String id) => subsection(id)?.subsection.isLocked ?? false;

  /// Whether there are problems that give points in the block called [id].
  bool givesPoints(String id) => places.any(
    (place) => place.unit.everything.any((it) => it.id == id && it.givesPoints),
  );

  /// The place of the block called [id], or null if it is no longer there.
  Place? whereIs(String id) =>
      places.where((place) => place.unit.has(id)).firstOrNull?.at(id);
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
  Subsection({
    required this.id,
    required this.name,
    required this.units,
    required this.assignmentKind,
    required this.due,
    required this.isLocked,
    required this.prerequisite,
    required this._timedExam,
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
    timedExam: json['special_exam_info'] == null
        ? null
        : Block._fromJson(id, json, blocks),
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

  /// The whole subsection as one block, if it is an exam that must be done
  /// within some minutes. Null if it isn't.
  final Block? _timedExam;
  bool get _isTimedExam => _timedExam != null;

  /// The lessons in its units, in order. The app shows nothing of an exam with
  /// a time limit, so that counts as one.
  late final List<Lesson> lessons = switch (_timedExam) {
    final exam? => [Lesson.wholeExam(exam)],
    null => [
      for (final unit in units)
        if (unit._lessons case final blocks)
          for (final (index, block) in blocks.indexed)
            Lesson(block, unit: unit, number: index + 1, count: blocks.length),
    ],
  };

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
    required this.page,
    required this.browserPage,
    required this.videoSource,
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
    page: _addressFrom(json['student_view_url']),
    browserPage: _addressFrom(json['lms_web_url']),
    videoSource: VideoSource.fromJson(json['student_view_data']),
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

  /// The web page that the server makes of this block alone. The app shows it.
  final Uri? page;

  /// Where it is on the website, for the phone's browser.
  final Uri? browserPage;

  /// Where the video is, if this is one and the app can play it.
  final VideoSource? videoSource;

  /// From 0 to 1. Null if there is nothing to complete, as with a discussion.
  final num? _completion;
  final bool _givesPoints;

  /// This one, its [parts], and theirs.
  Iterable<Block> get everything => [
    this,
    for (final part in parts) ...part.everything,
  ];

  /// Whether the block called [id] is this one, or something in it.
  bool has(String id) => everything.any((it) => it.id == id);

  /// The lessons in a unit. If there is only a library, they are what is in it.
  ///
  /// A problem bank stays one lesson. The server lists all its questions, also
  /// those that this learner didn't get. Only its page shows the right ones.
  List<Block> get _lessons => switch (parts) {
    [final only] when only.type == 'library_content' => only._lessons,
    _ => parts,
  };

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

/// A unit, or something in one, and where in the course it is.
class Place {
  const Place(this.section, this.subsection, this.unit, [this._part]);

  final Section section;
  final Subsection subsection;
  final Block unit;

  /// The id of something in the unit, if this is where that is.
  final String? _part;

  /// The block to open here: the unit, or what this is the place of.
  String get blockId => _part ?? unit.id;

  /// The place of the block called [part], which is in the unit.
  Place at(String part) => Place(section, subsection, unit, part);
}

/// Something in a unit that the learner has on a page of its own: a text, a
/// problem or a video.
class Lesson {
  const Lesson(
    this._block, {
    required this.unit,
    required this.number,
    required this.count,
  });

  /// An exam with a time limit, which stands in for its units.
  const Lesson.wholeExam(Block exam)
    : this(exam, unit: exam, number: 1, count: 1);

  /// Those that the app shows as the server's web page. It tells the learner
  /// about the others that it can't show them.
  static const _pages = {
    'html',
    'multilingual_text',
    'problem',
    'openassessment',
    'drag-and-drop-v2',
    'poll',
    'survey',
    // All that these give the learner is on one page. A library that is alone in
    // its unit isn't a lesson itself.
    'library_content',
    'itembank',
  };

  final Block _block;

  /// The unit that it is in, or itself if it is a whole exam.
  final Block unit;

  /// Which one it is of the [count] lessons in the unit, from 1.
  final int number;
  final int count;

  String get id => _block.id;
  String get name => _block.name;
  bool get isComplete => _block.isComplete;

  /// Where the video is, if this is one and the app can play it.
  VideoSource? get videoSource => _block.videoSource;

  /// Its web page, or null if the app doesn't show that.
  Uri? get page => _pages.contains(_block.type) ? _block.page : null;

  /// Where it is on the website, for the phone's browser.
  Uri? get browserPage => _block.browserPage;

  /// Whether the block called [id] is this lesson, or something in it, as the
  /// translations of a text are.
  bool has(String id) => _block.has(id);
}

/// A video in a course, among the others.
class Video {
  const Video(this._block, this.place);

  final Block _block;
  final Place place;

  String get id => _block.id;
  String get name => _block.name;
  bool get isComplete => _block.isComplete;

  /// Whether the app can show it. It shows nothing of an exam with a time limit.
  bool get isOpen =>
      !place.subsection.isLocked && !place.subsection._isTimedExam;

  /// Null if it isn't one that the app can play.
  VideoSource? get source => _block.videoSource;

  /// Which video the learner's place is in. Null if the app can't play it.
  VideoKey? get key => source?.keyIn(id);

  /// Where it is on the website, for the phone's browser.
  Uri? get browserPage => _block.browserPage;

  /// How much of it the learner watched, if they are at [place] in it. Whoever
  /// completed it watched all.
  int percentWatched(VideoPlace? place) =>
      isComplete ? 100 : ((place?.part ?? 0) * 100).floor();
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

Uri? _addressFrom(Object? json) => switch (textFrom(json)) {
  final address? => Uri.tryParse(address),
  null => null,
};
