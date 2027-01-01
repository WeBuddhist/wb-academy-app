import 'package:material_ui/material_ui.dart';

import '../core/announce.dart';
import '../core/motion.dart';
import '../core/parts/app_icon.dart';
import '../l10n/texts.dart';

/// Says that the learner completed the lesson on the page, when they have.
class CompletedMark extends StatefulWidget {
  const CompletedMark({required this.of, required this.isDone, super.key});

  /// The id of the lesson. Another one can take its place on the page.
  final String of;
  final bool isDone;

  @override
  State<CompletedMark> createState() => _CompletedMarkState();
}

class _CompletedMarkState extends State<CompletedMark> {
  @override
  void didUpdateWidget(CompletedMark before) {
    super.didUpdateWidget(before);
    if (widget.of == before.of && widget.isDone && !before.isDone) {
      announce(
        context,
        Texts.of(context).courseCourseContainerProgressCompleted,
      );
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: motion(context, gentle),
    // With nothing in it, it would take the whole bar from the name.
    child: widget.isDone
        ? LiveRegion(
            child: Icon(
              AppIcon.done.of(context),
              color: Theme.of(context).colorScheme.secondary,
              semanticLabel: Texts.of(context)
                  .courseCourseContainerProgressCompleted,
            ),
          )
        : const SizedBox.shrink(),
  );
}
