import 'package:material_ui/material_ui.dart';

import '../core/parts/page_body.dart';
import '../core/server/answer_cubit.dart';
import 'problem_card.dart';

/// The part of a page that stands in for courses which aren't here: why the
/// newest aren't, or an [outline] of where they will be. Takes no space if neither
/// is needed.
class ProblemOrOutline extends StatelessWidget {
  const ProblemOrOutline(
    this.state, {
    required this.isUnsure,
    required this.outline,
    required this.onTryAgain,
    required this.sides,
    required this.top,
    super.key,
  });

  final AnswerState<Object> state;

  /// Whether the app doesn't know yet what to show.
  final bool isUnsure;
  final Widget outline;
  final VoidCallback onTryAgain;

  /// The space to leave on both sides, from the page.
  final EdgeInsets sides;
  final double top;

  @override
  Widget build(BuildContext context) {
    final part = switch (state.problem) {
      final problem? => ProblemCard(
        problem,
        busy: state.busy,
        onTryAgain: onTryAgain,
      ),
      null when isUnsure => outline,
      null => null,
    };
    return part == null
        ? const SliverToBoxAdapter()
        : PagePart(sides: sides, top: top, child: part);
  }
}
