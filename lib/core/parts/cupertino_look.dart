import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Gives Cupertino's parts the app's colours and fonts. On their own they take
/// saffron for every link, which is too pale to read, and the iPhone's font.
CupertinoThemeData cupertinoLook(
  ColorScheme colors, {
  required TextStyle text,
  required TextStyle barTitle,
  required TextStyle tabLabel,
  required TextStyle largeTitle,
}) {
  final link = text.copyWith(color: colors.secondary);
  return CupertinoThemeData(
    primaryColor: colors.secondary,
    scaffoldBackgroundColor: colors.surface,
    // The page shows through a little, as below the iPhone's own bars.
    barBackgroundColor: colors.surfaceContainer.withValues(alpha: 0.94),
    textTheme: CupertinoTextThemeData(
      primaryColor: colors.secondary,
      textStyle: text,
      actionTextStyle: link,
      // Beside the title, on the same line.
      navActionTextStyle: barTitle.copyWith(
        color: colors.secondary,
        fontWeight: FontWeight.w400,
      ),
      navTitleTextStyle: barTitle,
      navLargeTitleTextStyle: largeTitle,
      tabLabelTextStyle: tabLabel,
    ),
  );
}
