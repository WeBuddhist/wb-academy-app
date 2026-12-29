import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// The layout of the page of each tab: its [title], and below it what [slivers]
/// makes with the space to leave on both sides.
class TabPage extends StatelessWidget {
  const TabPage({
    required this.title,
    required this.slivers,
    this.onRefresh,
    super.key,
  });

  /// A tablet leaves space on both sides.
  static const _widest = 800.0;

  final String title;
  final List<Widget> Function(EdgeInsets sides) slivers;

  /// What happens when the learner pulls the page down, if anything.
  final RefreshCallback? onRefresh;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: LayoutBuilder(
      builder: (context, screen) {
        final sides = EdgeInsets.symmetric(
          horizontal: max(16.0, (screen.maxWidth - _widest) / 2),
        );
        final page = CustomScrollView(
          // Can be pulled down even if everything fits.
          physics: onRefresh == null
              ? null
              : const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: sides.copyWith(top: 24),
              sliver: SliverToBoxAdapter(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                ),
              ),
            ),
            ...slivers(sides),
            const SliverPadding(padding: EdgeInsets.only(top: 24)),
          ],
        );
        return switch (onRefresh) {
          final refresh? => RefreshIndicator(onRefresh: refresh, child: page),
          null => page,
        };
      },
    ),
  );
}
