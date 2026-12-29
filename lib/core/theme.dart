import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'brand.dart';
import 'parts/cupertino_look.dart';
import 'settings/app_language.dart';

/// The look of the app, taken from the website.
ThemeData appTheme(Brightness brightness, AppLanguage language) {
  final colors = switch (brightness) {
    Brightness.light => _light,
    Brightness.dark => _dark,
  };
  final tibetan = language == AppLanguage.tibetan;
  // Learners write their names in Tibetan whatever the app's language is.
  const fallback = [Brand.tibetanFont];
  TextStyle heading(double size) => TextStyle(
    fontFamily: Brand.displayFont,
    fontFamilyFallback: fallback,
    fontSize: size,
    fontWeight: FontWeight.w500,
    // As high as the letters need, for names in Tibetan.
    height: kTextHeightNone,
    letterSpacing: 0,
  );
  // Tibetan letters are smaller at the same size, and stack upwards and down.
  TextStyle ordinary(double size, [FontWeight? weight]) => TextStyle(
    fontSize: tibetan ? size * 1.2 : size,
    fontWeight: weight,
    height: tibetan ? 1.7 : 1.45,
    letterSpacing: 0,
  );
  const corners = Brand.controlCorners;
  OutlineInputBorder border(Color color, [double width = 1.5]) =>
      OutlineInputBorder(
        borderRadius: corners,
        borderSide: BorderSide(color: color, width: width),
      );
  TextStyle onIPhone(TextStyle style) => style.copyWith(
    color: colors.onSurface,
    fontFamily: style.fontFamily ?? ordinaryFont(language),
    fontFamilyFallback: fallback,
  );
  final largeTitle = tibetan ? 28.0 : 36.0;
  final isIPhone = defaultTargetPlatform == TargetPlatform.iOS;
  return ThemeData(
    colorScheme: colors,
    cupertinoOverrideTheme: cupertinoLook(
      colors,
      text: onIPhone(ordinary(17)),
      barTitle: onIPhone(
        ordinary(
          17,
          FontWeight.w600,
        ).copyWith(fontSize: tibetan ? 18 : null, height: tibetan ? 1.3 : null),
      ),
      // Higher in Tibetan, or its vowels reach the icon above.
      tabLabel: onIPhone(
        ordinary(11, FontWeight.w600).copyWith(height: tibetan ? 2.25 : null),
      ),
      // Cupertino has room for a line of 44, and a little below it.
      largeTitle: onIPhone(
        heading(largeTitle).copyWith(height: 44 / largeTitle),
      ),
    ),
    // On an iPhone, what is touched gives way or fades, without a ripple.
    splashFactory: isIPhone ? NoSplash.splashFactory : null,
    highlightColor: isIPhone ? Colors.transparent : null,
    cardTheme: CardThemeData(
      color: colors.surfaceContainer,
      // In the dark, a shadow can't be seen.
      elevation: brightness == Brightness.light ? 2 : 0,
      shadowColor: colors.shadow,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: Brand.cardCorners,
        side: BorderSide(color: colors.outlineVariant),
      ),
    ),
    dividerTheme: DividerThemeData(color: colors.outlineVariant),
    dialogTheme: const DialogThemeData(
      shape: RoundedRectangleBorder(borderRadius: Brand.largeCardCorners),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      dragHandleColor: colors.outline,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Brand.largeCardCorners.topLeft,
        ),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? ordinary(12, FontWeight.w700).copyWith(color: colors.onSurface)
            : ordinary(
                12,
                FontWeight.w500,
              ).copyWith(color: colors.onSurfaceVariant),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      linearTrackColor: colors.surfaceDim,
      linearMinHeight: 8,
      borderRadius: corners,
    ),
    fontFamily: ordinaryFont(language),
    fontFamilyFallback: fallback,
    textTheme: TextTheme(
      headlineLarge: heading(36),
      headlineMedium: heading(32),
      headlineSmall: heading(26),
      titleLarge: heading(26),
      titleMedium: ordinary(18, FontWeight.w600),
      titleSmall: ordinary(14, FontWeight.w600),
      bodyLarge: ordinary(16),
      bodyMedium: ordinary(14),
      bodySmall: ordinary(12),
      labelLarge: ordinary(15, FontWeight.w600),
      labelMedium: ordinary(12, FontWeight.w500),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: colors.surfaceContainerHighest,
      border: border(colors.outline),
      enabledBorder: border(colors.outline),
      focusedBorder: border(colors.secondary, 2),
      // As many as they need. Without a number, Flutter allows only one.
      helperMaxLines: 20,
      errorMaxLines: 20,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        shape: const RoundedRectangleBorder(borderRadius: corners),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        foregroundColor: colors.onSurface,
        side: BorderSide(color: colors.outline, width: 1.5),
        shape: const RoundedRectangleBorder(borderRadius: corners),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: colors.secondary),
    ),
    listTileTheme: ListTileThemeData(selectedColor: colors.secondary),
  );
}

extension StyleForNames on TextStyle {
  /// For names of courses and what is in them, which can be in Tibetan whatever
  /// the app's language is. Each line is as high as its letters need.
  TextStyle get forNames => copyWith(height: kTextHeightNone);
}

/// For every field someone types in, together with [fieldLines]. As high as
/// Tibetan needs in any language, because names can be in Tibetan. Only a few
/// stacks from Sanskrit are taller still.
const fieldText = TextStyle(height: 1.7);

/// Lets a line in a field grow with its letters. Flutter otherwise gives it the
/// height of one font, and Tibetan loses what sticks out.
const fieldLines = StrutStyle(forceStrutHeight: false);

/// The font of ordinary text in [language], or null for the phone's own. A word
/// with letters from two fonts looks broken, and [Brand.uiFont] doesn't have
/// all the Vietnamese ones.
String? ordinaryFont(AppLanguage language) =>
    language == AppLanguage.vietnamese ? null : Brand.uiFont;

final _light = ColorScheme.fromSeed(seedColor: Brand.saffron).copyWith(
  primary: Brand.saffron,
  onPrimary: Brand.espresso,
  secondary: Brand.dharmaTeal,
  onSecondary: Brand.white,
  secondaryContainer: Brand.sand,
  onSecondaryContainer: Brand.espresso,
  surface: Brand.parchment,
  surfaceDim: Brand.sand,
  onSurface: Brand.espresso,
  onSurfaceVariant: Brand.deepBrown,
  surfaceContainerLowest: Brand.white,
  surfaceContainerLow: Brand.white,
  surfaceContainer: Brand.white,
  surfaceContainerHigh: Brand.white,
  surfaceContainerHighest: Brand.parchment,
  outline: Brand.clay,
  outlineVariant: Brand.dusk,
  shadow: Brand.espresso.withValues(alpha: 0.18),
  error: Brand.errorText,
  errorContainer: Brand.errorBackground,
  onErrorContainer: Brand.errorText,
);

final _dark =
    ColorScheme.fromSeed(
      seedColor: Brand.saffron,
      brightness: Brightness.dark,
    ).copyWith(
      primary: Brand.saffron,
      onPrimary: Brand.espresso,
      secondary: Brand.saffron,
      onSecondary: Brand.espresso,
      secondaryContainer: Brand.deepBrown,
      onSecondaryContainer: Brand.parchment,
      surface: Brand.espresso,
      surfaceDim: Brand.deepBrown,
      onSurface: Brand.parchment,
      onSurfaceVariant: Brand.bark,
      surfaceContainerLowest: Brand.espresso,
      surfaceContainerLow: Brand.cocoa,
      surfaceContainer: Brand.cocoa,
      surfaceContainerHigh: Brand.cocoa,
      surfaceContainerHighest: Brand.cocoa,
      outline: Brand.clay,
      outlineVariant: Brand.deepBrown,
      error: Brand.dangerBorder,
      errorContainer: Brand.wine,
      onErrorContainer: Brand.dangerBorder,
    );
