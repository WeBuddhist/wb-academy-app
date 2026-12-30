import 'package:material_ui/material_ui.dart';

import '../core/parts/app_icon.dart';

/// Fills the rest of a page that has no courses to show.
class NoCourses extends StatelessWidget {
  const NoCourses({
    required this.sides,
    required this.message,
    this.note,
    super.key,
  });

  /// The space to leave on both sides, from the page.
  final EdgeInsets sides;
  final String message;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final ThemeData(colorScheme: colors, :textTheme) = Theme.of(context);
    return SliverPadding(
      padding: sides,
      sliver: SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 56,
                backgroundColor: colors.secondaryContainer,
                foregroundColor: colors.onSurfaceVariant,
                child: Icon(AppIcon.learn.of(context), size: 56),
              ),
              const SizedBox(height: 24),
              Text(
                message,
                style: textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              if (note case final note?) ...[
                const SizedBox(height: 8),
                Text(note, textAlign: TextAlign.center),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
