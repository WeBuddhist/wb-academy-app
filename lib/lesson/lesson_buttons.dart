import 'package:material_ui/material_ui.dart';

import '../core/parts/buttons.dart';
import '../l10n/texts.dart';

/// The way to the lesson before and onwards.
class LessonButtons extends StatelessWidget {
  const LessonButtons({
    required this.onPrevious,
    required this.onNext,
    this.onFinish,
    this.isWaiting = false,
    super.key,
  });

  /// Null if there is none before.
  final VoidCallback? onPrevious;

  /// Null if there is none to go on to.
  final VoidCallback? onNext;

  /// Ends what the lessons belong to, when there is no next one. Null if there is
  /// nothing to end.
  final VoidCallback? onFinish;

  /// Whether the app waits for the server before it goes on. Nothing can be
  /// pressed then.
  final bool isWaiting;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final onwards = onNext ?? onFinish;
    if (onPrevious == null && onwards == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        spacing: 12,
        children: [
          if (onPrevious case final onPrevious?)
            Expanded(
              child: OtherButton(
                onPressed: isWaiting ? null : onPrevious,
                child: Text(texts.courseCoursewarePrevious),
              ),
            ),
          if (onwards != null)
            Expanded(
              child: MainButton(
                onPressed: onwards,
                busy: isWaiting,
                child: Text(
                  onNext == null
                      ? texts.courseCoursewareFinish
                      : texts.courseCoursewareNext,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
