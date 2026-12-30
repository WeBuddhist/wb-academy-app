import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/texts.dart';
import 'course.dart';

/// When [course] ends or, if it has no end or is still to begin, when it starts.
/// Null if nobody has said.
String? courseDates(BuildContext context, Course course) {
  final texts = Texts.of(context);
  final now = DateTime.now();
  final Course(:starts, :startsInWords, :ends) = course;
  final isToBegin = starts != null && starts.isAfter(now);
  if (ends != null && !isToBegin) {
    final label = course.hasEndedAt(now)
        ? texts.coreDateCourseEnded
        : texts.coreDateCourseEnds;
    return '$label ${dayInWords(context, ends)}';
  }
  if (starts == null) return null;
  return '${texts.coreDateCourseStarts} '
      '${startsInWords ?? dayInWords(context, starts)}';
}

/// The day of [date], as in `Mar 5, 2027`.
String dayInWords(BuildContext context, DateTime date) =>
    DateFormat.yMMMd(Localizations.localeOf(context).toString()).format(date);
