import '../l10n/texts.dart';

/// The lists on the Content tab.
enum ContentList {
  all,
  videos,
  assignments;

  String name(Texts texts) => switch (this) {
    all => texts.courseCourseContentAll,
    videos => texts.courseCourseContentVideos,
    assignments => texts.courseCourseContentAssignments,
  };
}
