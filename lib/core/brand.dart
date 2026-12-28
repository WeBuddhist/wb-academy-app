import 'dart:ui';

/// The colours of the WeBuddhist Academy website, by the names they have there.
/// They come from `paragon/_variables.scss` in its brand package. If a colour
/// changes there, change it here too.
abstract final class Brand {
  static const saffron = Color(0xFFE8873A);
  static const espresso = Color(0xFF1C0A00);
  static const deepSaffron = Color(0xFF6B3300);
  static const dharmaTeal = Color(0xFF0C4E68);
  static const white = Color(0xFFFFFFFF);
  static const parchment = Color(0xFFFDF6EC);
  static const sand = Color(0xFFF0E4CC);
  static const bark = Color(0xFFC4A882);
  static const clay = Color(0xFF8B6A50);
  static const deepBrown = Color(0xFF5A2D0C);
  static const errorText = Color(0xFF8B0000);
  static const dangerBorder = Color(0xFFE5A9A4);

  /// The light behind the website's sign-in page.
  static const glow = Color(0xFFF5DEC8);

  /// The website has no dark colours, so this one is ours: espresso, lighter.
  static const cocoa = Color(0xFF2E1A0E);

  /// Ordinary text. It has no Vietnamese letters.
  static const uiFont = 'DM Sans';

  /// Headings.
  static const displayFont = 'Cormorant Garamond';

  static const tibetanFont = 'Noto Serif Tibetan';
}
