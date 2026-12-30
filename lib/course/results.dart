import 'dart:math';

import '../core/progress.dart';

/// How far the learner is in a course and how well they do, as on its page about
/// their progress.
class Results {
  const Results({required this.unitsDone, required this.grades});

  /// Stands for the answer about a course without such a page.
  static const noPage = <String, Object?>{};

  /// Returns null if [json] is neither the server's answer about that nor
  /// [noPage].
  static Results? fromJson(Object? json) {
    if (json case Map(isEmpty: true)) {
      return const Results(unitsDone: null, grades: null);
    }
    if (json case {
      'completion_summary': {
        'complete_count': final num complete,
        'incomplete_count': final num incomplete,
        'locked_count': final num locked,
      },
      'course_grade': {'percent': final num grade},
      'grading_policy': {
        'assignment_policies': final List<Object?> policies,
        'grade_range': final Map<String, Object?> cutoffs,
      },
      'section_scores': final List<Object?> sections,
    }) {
      final units = (complete + incomplete + locked).toInt();
      final needed = cutoffs.values.whereType<num>();
      final kinds = {
        for (final policy in policies)
          if (policy case {'type': final String kind})
            kind: <AssignmentResult>[],
      };
      for (final section in sections) {
        if (section case {'subsections': final List<Object?> subsections}) {
          for (final subsection in subsections) {
            if (subsection case {
              'has_graded_assignment': true,
              'assignment_type': final String kind,
              'block_key': final String id,
            }) {
              kinds[kind]?.add((
                id: id,
                hasPoints: switch (subsection['num_points_earned']) {
                  final num points => points > 0,
                  _ => false,
                },
              ));
            }
          }
        }
      }
      return Results(
        // Counts what isn't released yet too.
        unitsDone: units == 0
            ? null
            : Progress(done: complete.toInt(), total: units),
        grades: Grades(
          percent: _percent(grade),
          neededPercent: needed.isEmpty ? null : _percent(needed.reduce(min)),
          weights: {
            for (final policy in policies)
              if (policy case {
                'type': final String kind,
                'weight': final num weight,
              })
                kind: _percent(weight),
          },
          kinds: {
            for (final MapEntry(key: name, value: assignments) in kinds.entries)
              if (assignments.isNotEmpty) name: assignments,
          },
        ),
      );
    }
    return null;
  }

  /// How many units. Null if there are none, or if the course has no such page.
  final Progress? unitsDone;

  /// Null if the course has no such page.
  final Grades? grades;

  static int _percent(num part) => (part * 100).round();
}

class Grades {
  const Grades({
    required this.percent,
    required this.neededPercent,
    required this.weights,
    required this.kinds,
  });

  /// The grade so far. What isn't handed in counts as nothing.
  final int percent;

  /// The grade that is needed to pass. Null if staff haven't said.
  final int? neededPercent;

  /// How much of the grade each kind of assignment is, in percent.
  final Map<String, int> weights;

  /// The assignments that count for the grade, by what staff call them, such as
  /// "Homework". Empty if there are none.
  final Map<String, List<AssignmentResult>> kinds;
}

/// An assignment, and whether the learner has any points for it.
typedef AssignmentResult = ({String id, bool hasPoints});
