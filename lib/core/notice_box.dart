import 'package:material_ui/material_ui.dart';

import 'brand.dart';
import 'parts/app_icon.dart';

/// Something about a course that the learner should know before anything else.
class NoticeBox extends StatelessWidget {
  const NoticeBox(this.text, {required this.icon, super.key});

  final String text;
  final AppIcon icon;

  @override
  Widget build(BuildContext context) {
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
            Icon(icon.of(context), color: colors.onSecondaryContainer),
            Expanded(
              child: Text(
                text,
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
