import 'package:material_ui/material_ui.dart';

import '../core/course.dart';
import '../core/parts/row_group.dart';
import '../core/progress.dart';
import '../core/video_place.dart';
import '../l10n/texts.dart';
import 'content_groups.dart';
import 'content_row.dart';
import 'contents.dart';
import 'course_standing.dart';
import 'progress_in_words.dart';
import 'subsection_screen.dart';
import 'video_picture.dart';

/// The videos of a course, by section.
class VideosList extends StatelessWidget {
  const VideosList(
    this.course,
    this.standing, {
    required this.sides,
    super.key,
  });

  final Course course;
  final CourseStanding standing;

  /// The space to leave on both sides, from the page.
  final EdgeInsets sides;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final Contents(:sections, :videos, :videosDone) = standing.contents;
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
    VideoPlace? placeIn(Video video) => standing.videoPlaces[video.key];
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
            for (final video in videos)
              contentRow(
                context,
                video.name,
                picture: VideoPicture(video, place: placeIn(video)),
                howFar: howFarInWords(
                  texts,
                  video.percentWatched(placeIn(video)),
                ),
                isDone: video.isComplete,
                isLocked: video.place.subsection.isLocked,
                about: video.place.subsection.name,
                onTap: () => openVideo(context, video, from: course.name),
              ),
          ],
        ),
      ),
    );
  }
}
