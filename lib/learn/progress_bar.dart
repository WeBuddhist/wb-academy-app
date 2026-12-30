import 'package:material_ui/material_ui.dart';

import '../core/motion.dart';
import 'progress.dart';

/// Shows how far the learner is. A screen reader needs words for it elsewhere.
class ProgressBar extends StatelessWidget {
  const ProgressBar(this.progress, {super.key}) : _onEdge = false;

  /// From one side of a card to the other, along the edge of its picture.
  const ProgressBar.onEdge(this.progress, {super.key}) : _onEdge = true;

  final Progress progress;
  final bool _onEdge;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    // Moves when the learner has done more.
    child: TweenAnimationBuilder(
      tween: Tween(end: progress.part),
      duration: motion(context, const Duration(milliseconds: 600)),
      curve: Curves.easeOutCubic,
      builder: (_, part, _) => LinearProgressIndicator(
        value: part,
        minHeight: _onEdge ? 6 : null,
        borderRadius: _onEdge ? BorderRadius.zero : null,
      ),
    ),
  );
}
