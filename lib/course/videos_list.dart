import 'package:material_ui/material_ui.dart';

import '../core/course.dart';
import '../core/parts/app_icon.dart';
import '../core/parts/row_group.dart';
import '../core/progress.dart';
import '../l10n/texts.dart';
import 'content_groups.dart';
import 'content_row.dart';
import 'contents.dart';
import 'progress_in_words.dart';
import 'subsection_screen.dart';

/// The videos of a course, by section.
class VideosList extends StatelessWidget {
  const VideosList(
    this.course,
    this.contents, {
    required this.sides,
    super.key,
  });

  final Course course;
  final Contents contents;

  /// The space to leave on both sides, from the page.
  final EdgeInsets sides;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final Contents(:sections, :videos, :videosDone) = contents;
    if (videos.isEmpty) {
      return NothingListed(texts.courseErrorVideosUnavailable, sides: sides);
    }
    return ContentGroups(
      done: videosDone,
      doneInWords: (done) => videosInWords(texts, done),
      nothingLeft: texts.courseCourseCarouselAllVideosCompleted,
      groups: [
        for (final section in sections)
          ?_group(context, section, [
            for (final video in videos)
              if (video.place.section == section) video,
          ]),
      ],
      sides: sides,
    );
  }

  ContentGroup? _group(
    BuildContext context,
    Section section,
    List<Video> videos,
  ) {
    final texts = Texts.of(context);
    final done = Progress.of(videos, (it) => it.isComplete);
    if (done == null) return null;
    return (
      id: section.id,
      isDone: done.isAll,
      child: NamedGroup(
        section.name,
        note: Text(
          texts.courseCourseProgressWatched(done.done, done.total),
          semanticsLabel: texts.courseAccessibilityAssignmentCompletion(
            done.done,
            done.total,
          ),
        ),
        group: RowGroup(
          rows: [
            for (final Video(:name, :place, :isComplete) in videos)
              contentRow(
                context,
                name,
                icon: AppIcon.video,
                isDone: isComplete,
                isLocked: place.subsection.isLocked,
                about: place.subsection.name,
                onTap: () => openPlace(context, place, from: course.name),
              ),
          ],
        ),
      ),
    );
  }
}
