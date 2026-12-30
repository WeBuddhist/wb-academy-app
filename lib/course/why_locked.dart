import 'package:material_ui/material_ui.dart';

import '../core/brand.dart';
import '../core/course.dart';
import '../core/parts/app_icon.dart';
import '../l10n/texts.dart';

/// Says why the learner can't open a course.
class WhyLocked extends StatelessWidget {
  const WhyLocked(this.lock, {super.key});

  final Lock lock;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final ThemeData(colorScheme: colors, :textTheme) = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: Brand.controlCorners,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          spacing: 12,
          children: [
            Icon(
              AppIcon.locked.of(context),
              color: colors.onSecondaryContainer,
            ),
            Expanded(
              child: Text(
                switch (lock) {
                  NotStarted() => texts.courseOutlineCourseHasntStarted,
                  AccessExpired(:final inWords) => inWords,
                  NoAccess() => texts.courseErrorCourseAccessUnavailable,
                },
                style: textTheme.bodyLarge!.copyWith(
                  color: colors.onSecondaryContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
