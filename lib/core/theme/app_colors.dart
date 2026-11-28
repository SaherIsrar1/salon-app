import 'package:material_ui/material_ui.dart';

/// All brand colors in ONE place, taken from https://momentssalon.net/
/// (full list: brand_assets/brand-kit/brand-kit.json).
/// Use these names everywhere instead of typing hex codes in screens.
///
/// The names still say "rose" from the first version; the values are the brand magenta.
class AppColors {
  AppColors._();

  static const Color rose = Color(0xFFA5196F); // BRAND MAGENTA: buttons, selected tabs, links
  static const Color deepRose = Color(0xFF87145B); // darker magenta: headings, emphasis (derived)
  static const Color paleRose = Color(0xFFF6E8F1); // soft backgrounds, offer cards (derived tint)
  static const Color white = Color(0xFFFFFFFF);
  static const Color softNeutral = Color(0xFFFBF4F8); // alternate backgrounds (derived tint)
  static const Color charcoal = Color(0xFF343434); // headings and main text (website)
  static const Color muted = Color(0xFF747474); // secondary text (website)
  static const Color success = Color(0xFF66856F); // confirmed / completed
  static const Color warning = Color(0xFFB78343); // pending
  static const Color danger = Color(0xFFB65A62); // rejected / cancelled
  static const Color border = Color(0xFFEDD1E2); // soft magenta border (derived)

  /// A very light version of a color (used for status chips and banners).
  static Color tint(Color color, [double amount = 0.14]) =>
      Color.alphaBlend(color.withValues(alpha: amount), Colors.white);
}
