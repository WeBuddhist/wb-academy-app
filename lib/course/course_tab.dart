import '../core/parts/app_icon.dart';
import '../core/parts/tab_row.dart';
import '../l10n/texts.dart';

/// The tabs in a course.
enum CourseTab {
  home,
  content,
  progress,
  dates,
  downloads,
  discussions,
  more;

  TabFace face(Texts texts) => switch (this) {
    home => (name: texts.courseCourseContainerHome, icon: AppIcon.home),
    content => (
      name: texts.courseCourseContainerContent,
      icon: AppIcon.content,
    ),
    progress => (
      name: texts.courseCourseContainerProgress,
      icon: AppIcon.progress,
    ),
    dates => (name: texts.courseCourseContainerDates, icon: AppIcon.dates),
    downloads => (name: texts.courseDownloadDownloads, icon: AppIcon.downloads),
    discussions => (
      name: texts.courseCourseContainerDiscussions,
      icon: AppIcon.discussions,
    ),
    more => (name: texts.courseCourseContainerHandouts, icon: AppIcon.other),
  };
}
