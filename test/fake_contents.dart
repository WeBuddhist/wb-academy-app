import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'fake_lms.dart';

/// Something in a course: a section, a subsection, a unit, or what is in one.
class FakeBlock {
  FakeBlock.section(this.name, this.parts)
    : type = 'chapter',
      done = null,
      kind = null,
      due = null;

  /// With a [kind], such as "Homework", it is an assignment. [due] is as in
  /// `2027-03-05T12:00:00Z`.
  FakeBlock.subsection(
    this.name,
    this.parts, {
    this.kind,
    this.due,
    this.isLocked = false,
    this.lockedBy,
    this.isHidden = false,
    this.isTimed = false,
    this.isReleased = true,
    this.isGradeSecret = false,
  }) : type = 'sequential',
       done = null;

  FakeBlock.unit(this.name, this.parts)
    : type = 'vertical',
      done = null,
      kind = null,
      due = null;

  FakeBlock.text({this.name = 'Text', this.done = false})
    : type = 'html',
      parts = const [],
      kind = null,
      due = null;

  /// A text in several languages. The learner completes it, not its [parts].
  FakeBlock.translated({this.done = false})
    : type = 'multilingual_text',
      name = 'Multilingual Text',
      parts = [FakeBlock.text(), FakeBlock.text()],
      kind = null,
      due = null;

  /// [youTube] is its name there, if it is there. [file] is the address of our
  /// own, such as '/talk.mp4' on the [FakeContents.site]. [transcripts] has the
  /// file for each language, or null for one that the server only promises.
  FakeBlock.video(
    this.name, {
    this.done = false,
    this.youTube = 'abcDEF_-123',
    this.file,
    this.transcripts = const {},
  }) : type = 'video',
       parts = const [],
       kind = null,
       due = null;

  FakeBlock.problem({this.done = false})
    : type = 'problem',
      name = 'Problem',
      parts = const [],
      kind = null,
      due = null;

  /// Any other, by the server's word for its kind.
  FakeBlock.other(this.type, {this.done = false})
    : name = type,
      parts = const [],
      kind = null,
      due = null;

  /// Gives each learner some lessons. [parts] are those that this one got.
  FakeBlock.library(this.parts)
    : type = 'library_content',
      name = 'Questions',
      done = null,
      kind = null,
      due = null;

  /// Gives each learner some of its [parts]. The server lists them all.
  FakeBlock.bank(this.parts)
    : type = 'itembank',
      name = 'Problem bank',
      done = null,
      kind = null,
      due = null;

  /// Nobody can complete one.
  FakeBlock.discussion()
    : type = 'discussion',
      name = 'Discussion',
      parts = const [],
      done = null,
      kind = null,
      due = null;

  FakeBlock._course(this.parts)
    : type = 'course',
      name = 'Course',
      done = null,
      kind = null,
      due = null;

  final String type;
  final String name;
  final List<FakeBlock> parts;

  /// Whether the learner completed it. Null if the server only knows that of its
  /// [parts], or if there is nothing to complete.
  bool? done;
  final String? kind;
  final String? due;

  /// Where a video is. It can also be on the website alone, and then the server
  /// says nothing else about it.
  String? youTube;
  String? file;
  Map<String, String?> transcripts = const {};

  /// Whether the learner must first complete another subsection.
  bool isLocked = false;

  /// The one to complete first, for a locked subsection.
  FakeBlock? lockedBy;

  /// Whether staff hide it, as they can once it was due. It still counts.
  bool isHidden = false;

  /// Whether it is an exam that must be done within some minutes.
  bool isTimed = false;

  /// Whether its day has come. Until then, the server only counts it.
  bool isReleased = true;

  /// Whether staff never show what the learner got for it. It counts for the
  /// grade, but the server leaves it out when it lists what does.
  bool isGradeSecret = false;

  Iterable<FakeBlock> get all => [this, for (final part in parts) ...part.all];

  Iterable<FakeBlock> of(String type) => all.where((it) => it.type == type);

  bool get _hasScore =>
      const {'problem', 'openassessment', 'drag-and-drop-v2'}.contains(type);

  /// As the server counts for the progress page.
  bool get isComplete => switch (type) {
    'discussion' => true,
    _ when done ?? false => true,
    _ when parts.isNotEmpty => parts.every((it) => it.isComplete),
    _ => done ?? true,
  };

  /// As the server counts for the Learn tab. Only what gives points matters.
  bool get isHandedIn => parts.isNotEmpty
      ? parts.every((it) => it.isHandedIn)
      : switch (type) {
          _ when _hasScore => done!,
          'chapter' || 'sequential' || 'vertical' => false,
          _ => true,
        };

  /// As the server says of each part of a course. It has its own idea of a part
  /// without parts, and calls it not complete.
  int? get completion => switch (type) {
    'discussion' => null,
    _ when done ?? false => 1,
    _ when parts.isNotEmpty =>
      parts
              .where((it) => it.type != 'discussion')
              .every((it) => it.completion == 1)
          ? 1
          : 0,
    _ => switch (done) {
      null => null,
      final done => done ? 1 : 0,
    },
  };
}

/// The part of Open edX that knows what is in a course and how far the learner
/// is. Every course has the same in it. It begins with two sections: the learner
/// has completed the first unit, and stopped in the second.
///
/// Its answers follow the server's code.
class FakeContents {
  static const _blocks = '/api/mobile/v4/course_info/blocks/';
  static const _progress = '/api/course_home/progress/';
  static const _transcript = '/handler_noauth/transcript/download';

  /// Whether this part of the server answers for [path], if the learner is called
  /// [username].
  static bool isFor(String path, String? username) =>
      path == _blocks ||
      path.startsWith(_progress) ||
      path.startsWith(_place(username));

  static String _place(String? username) =>
      '/api/mobile/v1/users/$username/course_status_info/';

  late List<FakeBlock> sections = [
    FakeBlock.section('Week 1', [
      FakeBlock.subsection('Getting started', [
        FakeBlock.unit('Welcome', [
          FakeBlock.text(done: true),
          FakeBlock.video('A greeting', done: true),
          FakeBlock.discussion(),
        ]),
        lastUnit,
      ]),
      FakeBlock.subsection('First homework', kind: 'Homework', [
        FakeBlock.unit('Questions', [FakeBlock.text(), FakeBlock.problem()]),
      ]),
    ]),
    FakeBlock.section('Week 2', [
      FakeBlock.subsection('Final exam', kind: 'Exam', [
        FakeBlock.unit('The exam', [FakeBlock.problem()]),
      ]),
    ]),
  ];

  /// Where the learner completed something last.
  FakeBlock lastUnit = FakeBlock.unit('How to read', [
    FakeBlock.text(done: true),
    FakeBlock.video('Reading aloud'),
  ]);

  /// What the learner completed last. Null if they completed nothing yet.
  late FakeBlock? last = lastUnit.parts.first;

  /// Where the app believes the website is.
  String site = 'https://staging.sherab.org';

  /// The learner's grade, and what each grade needs, from 0 to 1.
  double grade = 0;
  Map<String, double> cutoffs = {'Pass': 0.5};

  /// How many units the server counts that aren't released yet. Only the progress
  /// page knows of them.
  int unreleased = 0;

  /// How many points the learner has for each assignment that they handed in.
  int points = 1;

  /// What the server answers instead, if it has trouble with [troubleWith].
  int trouble = HttpStatus.internalServerError;

  /// Which addresses the server has trouble with, by a part of them.
  String? troubleWith;

  /// What the app may not say is completed, though it should be.
  FakeBlock? refuses;

  /// Holds back only how far the learner is.
  Completer<void>? holdsProgress;

  /// Holds back only what is in the course.
  Completer<void>? holdsContents;

  /// Holds back only the answer to what the app says is completed.
  Completer<void>? holdsReports;

  /// Holds back only the transcripts of videos.
  Completer<void>? holdsTranscripts;

  /// The courses that the app asked about, in order.
  final asked = <String>[];

  late var _all = <FakeBlock>[];

  static String _id(int number, FakeBlock block) =>
      'block-v1:Demo+type@${block.type}+block@$number';

  /// What the server calls [block], once the app has asked about a course.
  String idOf(FakeBlock block) => _id(_all.indexOf(block), block);

  /// The learner completes [block], and the server knows.
  void complete(FakeBlock block) {
    block.done = true;
    last = block;
  }

  /// What the app itself said that the learner completed, in order.
  final reported = <String>[];

  /// Takes in what the app says that the learner completed, if [json] says it as
  /// the real server wants it.
  Future<void> answerReport(HttpRequest request, Object? json) async {
    await FakeLms.holdBack(holdsReports);
    if (troubleWith case final part? when request.uri.path.contains(part)) {
      request.response.statusCode = trouble;
      return;
    }
    if (json
        case {
          'username': 'tashi',
          'course_key': final String course,
          'blocks': final Map<String, Object?> blocks,
        }
        when asked.contains(course) &&
            blocks.values.every((it) => it == 1) &&
            !blocks.keys.any((it) => refuses != null && it == idOf(refuses!))) {
      for (final id in blocks.keys) {
        complete(_all.singleWhere((it) => idOf(it) == id));
        reported.add(id);
      }
      request.response.write('{"detail": "ok"}');
    } else {
      request.response.statusCode = HttpStatus.badRequest;
    }
  }

  /// Whether [answerWithTranscript] is for [path].
  static bool isTranscript(String path) => path.endsWith(_transcript);

  /// Anyone may have one. The server promises more of them than it has.
  Future<void> answerWithTranscript(HttpRequest request) async {
    final block = request.uri.pathSegments[3];
    final video = _all.singleWhere((it) => idOf(it) == block);
    await FakeLms.holdBack(holdsTranscripts);
    switch (video.transcripts[request.uri.queryParameters['lang']]) {
      case final file?:
        request.response
          ..headers.contentType = ContentType(
            'application',
            'x-subrip',
            charset: 'utf-8',
          )
          ..write(file);
      case null:
        request.response.statusCode = HttpStatus.notFound;
    }
  }

  Future<void> answer(HttpRequest request) async {
    final path = request.uri.path;
    if (path.startsWith(_progress)) await FakeLms.holdBack(holdsProgress);
    if (path == _blocks) await FakeLms.holdBack(holdsContents);
    if (troubleWith case final part? when path.contains(part)) {
      request.response.statusCode = trouble;
      return;
    }
    final course = FakeBlock._course(sections);
    _all = course.all.toList();
    if (path == _blocks) {
      final asks = request.uri.queryParameters;
      asked.add(asks['course_id']!);
      if (asks['username'] == null) {
        request.response.statusCode = HttpStatus.badRequest;
        return;
      }
      request.response.write(jsonEncode(_contents(course, asks)));
    } else if (path.startsWith(_progress)) {
      request.response.write(jsonEncode(_howFar(course)));
    } else {
      request.response.write(
        jsonEncode({
          'last_visited_module_id': idOf(course),
          'last_visited_module_path': [idOf(course)],
          'last_visited_block_id': last == null ? '' : idOf(last!),
        }),
      );
    }
  }

  Map<String, Object?> _contents(FakeBlock course, Map<String, String> asks) {
    final fields = asks['requested_fields']!.split(',');
    // Unless the app says so, the server leaves out what is in what.
    final deep = int.parse(asks['nav_depth'] ?? '0') >= 4;
    final blocks = <String, Object?>{};
    bool shows(FakeBlock block) =>
        block.isReleased &&
        !block.isHidden &&
        (!block.isLocked || fields.contains('show_gated_sections')) &&
        (!block.isTimed || fields.contains('special_exam_info'));
    void add(FakeBlock block, {String? kind, bool inLocked = false}) {
      final inKind = kind ?? block.kind;
      final isLocked = inLocked || block.isLocked;
      final parts = block.parts.where(shows);
      final all = {
        'graded': inKind != null,
        'format': inKind,
        'due': block.due,
        'has_score': block._hasScore,
        'special_exam_info': block.isTimed
            ? {'short_description': 'Timed Exam'}
            : null,
        'completion': block.completion,
        'gated_content': isLocked
            ? {
                'gated': true,
                'prereq_id': switch (block.lockedBy) {
                  final first? => idOf(first),
                  null => 'block-v1:Demo+type@sequential+block@hidden',
                },
                'prereq_section_name': block.lockedBy?.name ?? 'Hidden',
              }
            : null,
      };
      blocks[idOf(block)] = {
        'id': idOf(block),
        'type': block.type,
        'display_name': block.name,
        'student_view_url': '$site/xblock/${idOf(block)}',
        'lms_web_url': '$site/courses/course-v1:Demo/jump_to/${idOf(block)}',
        if (asks['student_view_data'] == 'video' && block.type == 'video')
          'student_view_data': _videoData(block),
        for (final field in fields) field: ?all[field],
        if (deep) 'descendants': [for (final part in parts) idOf(part)],
      };
      for (final part in parts) {
        add(part, kind: inKind, inLocked: isLocked);
      }
    }

    add(course);
    final assignments = course.all.where((it) => it.kind != null);
    return {
      'root': idOf(course),
      'blocks': blocks,
      'course_progress': {
        'total_assignments_count': assignments.length,
        'assignments_completed': assignments
            .where((it) => it.isHandedIn)
            .length,
      },
    };
  }

  Map<String, Object?> _videoData(FakeBlock video) {
    final FakeBlock(:youTube, :file, :transcripts) = video;
    if (youTube == null && file == null) return {'only_on_web': true};
    return {
      'only_on_web': false,
      // The server doesn't know it of one that is on YouTube.
      'duration': 0,
      'transcripts': {
        for (final language in transcripts.keys)
          language:
              '$site/courses/course-v1:Demo/xblock/${idOf(video)}'
              '$_transcript?lang=$language',
      },
      'encoded_videos': {
        if (file != null)
          'fallback': {
            'url': file.startsWith('/') ? '$site$file' : file,
            'file_size': 0,
          },
        if (youTube != null)
          'youtube': {
            'url': 'https://www.youtube.com/watch?v=$youTube',
            'file_size': 0,
            'stream_priority': 0,
          },
      },
      'all_sources': [?file],
    };
  }

  Map<String, Object?> _howFar(FakeBlock course) {
    final units = course.of('vertical');
    // The server begins to count once the learner has completed something.
    final complete = last == null
        ? 0
        : units.where((it) => it.isComplete).length;
    return {
      'completion_summary': {
        'complete_count': complete,
        'incomplete_count': units.length - complete + unreleased,
        'locked_count': 0,
      },
      'course_grade': {
        'letter_grade': null,
        'percent': grade,
        'is_passing': false,
      },
      'grading_policy': {
        'assignment_policies': [
          for (final (kind, weight) in [('Homework', 0.4), ('Exam', 0.6)])
            {
              'num_droppable': 0,
              'num_total': 1.0,
              'short_label': kind,
              'type': kind,
              'weight': weight,
            },
        ],
        'grade_range': cutoffs,
      },
      'section_scores': [
        for (final section in course.of('chapter'))
          {
            'display_name': section.name,
            'subsections': [
              for (final subsection in section.parts)
                if (subsection.isReleased && !subsection.isGradeSecret)
                  {
                    'assignment_type': subsection.kind,
                    'block_key': idOf(subsection),
                    'display_name': subsection.name,
                    'due': subsection.due,
                    'has_graded_assignment': subsection.kind != null,
                    'num_points_earned': subsection.isHandedIn ? points : 0,
                  },
            ],
          },
      ],
    };
  }
}
