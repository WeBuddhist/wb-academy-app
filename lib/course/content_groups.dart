import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/parts/buttons.dart';
import '../core/parts/heading.dart';
import '../core/parts/page_body.dart';
import '../core/parts/wait.dart';
import '../core/progress.dart';
import '../core/progress_bar.dart';
import '../core/theme.dart';
import '../l10n/texts.dart';
import 'content_cubit.dart';

/// A list on the Content tab: how far the learner is, and below it its [groups],
/// of which those that are completed can be hidden.
class ContentGroups extends StatelessWidget {
  const ContentGroups({
    required this.done,
    required this.doneInWords,
    required this.groups,
    required this.sides,
    this.next,
    this.nothingLeft,
    super.key,
  });

  /// Null if the app doesn't know.
  final Progress? done;
  final Text Function(Progress done) doneInWords;

  final List<ContentGroup> groups;

  /// The space to leave on both sides, from the page.
  final EdgeInsets sides;

  /// Above the groups, if anything.
  final Widget? next;

  /// What to say when no group has anything left to do, if anything.
  final String? nothingLeft;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final cubit = context.watch<ContentCubit>();
    final showsCompleted = cubit.state.showsCompleted;
    final shown = [
      for (final group in groups)
        if (showsCompleted || !group.isDone) group,
    ];
    return SliverMainAxisGroup(
      slivers: [
        PagePart(
          sides: sides,
          top: 20,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              if (done case final done?) ProgressBar(done),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                children: [
                  if (done case final done?) doneInWords(done),
                  if (groups.any((it) => it.isDone))
                    LinkButton(
                      onPressed: () =>
                          cubit.showCompleted(shows: !showsCompleted),
                      child: Text(
                        showsCompleted
                            ? texts.courseCourseProgressHideCompleted
                            : texts.courseCourseProgressViewCompleted,
                      ),
                    ),
                ],
              ),
              if (nothingLeft case final nothingLeft?
                  when groups.every((it) => it.isDone))
                Text(nothingLeft),
              ?next,
            ],
          ),
        ),
        SliverPadding(
          padding: sides.copyWith(top: 12),
          sliver: SliverList.separated(
            itemCount: shown.length,
            itemBuilder: (_, index) => KeyedSubtree(
              key: ValueKey(shown[index].id),
              child: shown[index].child,
            ),
            separatorBuilder: (_, _) => const SizedBox(height: 12),
          ),
        ),
      ],
    );
  }
}

/// Where the groups will be, while the app waits for them.
class ContentOutline extends StatelessWidget {
  const ContentOutline({super.key});

  @override
  Widget build(BuildContext context) => Outline(
    child: Column(
      spacing: 12,
      children: [
        for (var group = 0; group < 3; group++)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                spacing: 20,
                children: [
                  OutlineBlock(width: 0.5, height: 18),
                  OutlineBlock(width: 0.8, height: 14),
                  OutlineBlock(width: 0.7, height: 14),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

/// Things in a course that belong together, such as the videos of a section.
typedef ContentGroup = ({String id, bool isDone, Widget child});

/// A [group] of rows below its [name], with a [note] beside it.
class NamedGroup extends StatelessWidget {
  const NamedGroup(this.name, {required this.group, this.note, super.key});

  final String name;
  final Text? note;
  final Widget group;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 12,
          children: [
            Heading.ofPart(
              child: Text(
                name,
                style: Theme.of(context).textTheme.titleMedium!.forNames,
              ),
            ),
            ?note,
          ],
        ),
      ),
      group,
    ],
  );
}

/// What a page about a course says when it has nothing to list.
class NothingListed extends StatelessWidget {
  const NothingListed(this.text, {required this.sides, super.key});

  final String text;

  /// The space to leave on both sides, from the page.
  final EdgeInsets sides;

  @override
  Widget build(BuildContext context) => PagePart(
    sides: sides,
    top: 24,
    child: Text(text, textAlign: TextAlign.center),
  );
}
