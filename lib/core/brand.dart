import 'package:flutter/painting.dart';

/// The colours of the WeBuddhist Academy website, by the names they have there,
/// and its fonts and corners.
/// They come from `paragon/_variables.scss` in its brand package. If a colour
/// changes there, change it here too.
abstract final class Brand {
  static const saffron = Color(0xFFE8873A);
  static const espresso = Color(0xFF1C0A00);
  static const dharmaTeal = Color(0xFF0C4E68);
  static const white = Color(0xFFFFFFFF);
  static const parchment = Color(0xFFFDF6EC);
  static const sand = Color(0xFFF0E4CC);
  static const dusk = Color(0xFFE0D0B0);
  static const bark = Color(0xFFC4A882);
  static const clay = Color(0xFF8B6A50);
  static const deepBrown = Color(0xFF5A2D0C);
  static const errorText = Color(0xFF8B0000);
  static const errorBackground = Color(0xFFFDEAEA);
  static const dangerBorder = Color(0xFFE5A9A4);

  /// The light behind the website's sign-in page.
  static const glow = Color(0xFFF5DEC8);

  /// The website has no dark colours, so these are ours: espresso, lighter, and
  /// the background of an error.
  static const cocoa = Color(0xFF2E1A0E);
  static const wine = Color(0xFF4A1512);

  /// The corners of its cards.
  static const cardCorners = BorderRadius.all(Radius.circular(14));

  /// The corners of its larger cards, such as the one to sign in.
  static const largeCardCorners = BorderRadius.all(Radius.circular(20));

  /// The corners of its buttons and fields.
  static const controlCorners = BorderRadius.all(Radius.circular(10));

  /// Ordinary text. It has no Vietnamese letters.
  static const uiFont = 'DM Sans';

  /// Headings.
  static const displayFont = 'Cormorant Garamond';

  static const tibetanFont = 'Noto Serif Tibetan';
}
