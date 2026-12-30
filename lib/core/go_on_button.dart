import 'package:material_ui/material_ui.dart';

import '../l10n/texts.dart';
import 'parts/app_icon.dart';
import 'parts/buttons.dart';
import 'theme.dart';

/// The button to start a course, or to go on where the learner was: in [unit],
/// if its name is known.
class GoOnButton extends StatelessWidget {
  const GoOnButton({
    required this.started,
    required this.unit,
    required this.onPressed,
    super.key,
  });

  final bool started;
  final String? unit;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final theme = Theme.of(context);
    return MainButton(
      onPressed: onPressed,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 6,
              children: [
                Icon(AppIcon.goOn.of(context), size: 22),
                Flexible(
                  child: Text(
                    started
                        ? texts.dashboardLearnPrimaryCardResume
                        : texts.dashboardLearnPrimaryCardStartCourse,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
            if (unit case final unit?)
              Text(
                unit,
                style: theme.textTheme.bodyMedium!.forNames.copyWith(
                  color: theme.colorScheme.onPrimary,
                ),
                textAlign: TextAlign.center,
              ),
          ],
        ),
      ),
    );
  }
}
