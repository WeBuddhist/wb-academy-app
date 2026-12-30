import 'package:material_ui/material_ui.dart';

import '../l10n/texts.dart';
import 'course.dart';
import 'notice_box.dart';
import 'parts/app_icon.dart';

/// Says why the learner can't open a course.
class WhyLocked extends StatelessWidget {
  const WhyLocked(this.lock, {super.key});

  final Lock lock;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    return NoticeBox(switch (lock) {
      NotStarted() => texts.courseOutlineCourseHasntStarted,
      AccessExpired(:final inWords) => inWords,
      NoAccess() => texts.courseErrorCourseAccessUnavailable,
    }, icon: AppIcon.locked);
  }
}
