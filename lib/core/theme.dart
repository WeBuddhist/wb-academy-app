import 'package:material_ui/material_ui.dart';

/// The look of the app, taken from the iOS app.
final ThemeData appTheme = _theme();

const _orange = Color(0xFFFC7F44);
const _ink = Color(0xFF19212F);
const _outline = Color(0xFF97A5BB);
const _error = Color(0xFFD1103F);

ThemeData _theme() {
  const corners = BorderRadius.all(Radius.circular(8));
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: corners,
        borderSide: BorderSide(color: color, width: width),
      );
  return ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: _orange).copyWith(
      primary: _orange,
      onPrimary: Colors.white,
      surface: Colors.white,
      onSurface: _ink,
      outline: _outline,
      error: _error,
    ),
    textTheme: const TextTheme(
      displaySmall: TextStyle(fontSize: 36, fontWeight: FontWeight.bold),
      titleLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      border: border(_outline),
      enabledBorder: border(_outline),
      focusedBorder: border(_orange, 2),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        shape: const RoundedRectangleBorder(borderRadius: corners),
      ),
    ),
  );
}
