import 'package:flutter/material.dart';

/// WinDeck design tokens — runtime AMOLED-black / soft-light palette, one blue
/// accent and liquid-glass surfaces.
///
/// The palette is read through getters so the whole app can flip between dark
/// and light without a second set of widgets: [apply] is called once per build
/// by `WinDeckApp` before the tree is built, and every colour below resolves
/// from the current brightness. Nothing here is `const` on purpose — a colour
/// that can change at runtime cannot be a compile-time constant.
class Wd {
  Wd._();

  static Brightness _brightness = Brightness.dark;

  static bool get isLight => _brightness == Brightness.light;

  /// Called once per frame by `WinDeckApp` before building the tree.
  static void apply(Brightness brightness) => _brightness = brightness;

  // -------------------------------------------------------------------- tones
  static const Color accentDark = Color(0xFF0A84FF);
  static const Color accentLight = Color(0xFF4DA3FF);

  /// The only accent in the app. Darker on light ground so it stays readable
  /// (and tappable) on white surfaces.
  static Color get accent => isLight ? const Color(0xFF0B6FE4) : accentDark;
  static Color get accentSoft => isLight ? const Color(0xFF3D8DF0) : accentLight;

  static const Color danger = Color(0xFFFF453A);
  static const Color dangerDark = Color(0xFFD70015);
  static const Color success = Color(0xFF30D158);
  static const Color successDark = Color(0xFF0E9F4F);
  static const Color warning = Color(0xFFE0A100);

  // Legacy aliases kept so existing call sites keep working.
  static Color get accentLightTone => accentSoft;

  /// Named hues used by feature cards, tuned per brightness.
  static Color get red => isLight ? dangerDark : const Color(0xFFFF453A);
  static Color get green => isLight ? successDark : const Color(0xFF30D158);
  static Color get orange => isLight ? const Color(0xFFC97A00) : const Color(0xFFFF9F0A);
  static Color get amber => isLight ? const Color(0xFFB07A00) : const Color(0xFFF59E0B);
  static Color get yellow => isLight ? const Color(0xFF9A7B00) : const Color(0xFFFFD60A);
  static Color get blue => isLight ? const Color(0xFF1D6FE0) : const Color(0xFF4DA3FF);
  static Color get pink => isLight ? const Color(0xFFD6336C) : const Color(0xFFFF375F);
  static Color get teal => isLight ? const Color(0xFF0E8F80) : const Color(0xFF40E0D0);
  static Color get grey => isLight ? const Color(0xFF6B7280) : const Color(0xFF9CA3AF);
  static const Color spotify = Color(0xFF1DB954);

  // ------------------------------------------------------------------- ground
  /// Page background. True black on OLED, a soft paper grey in light mode.
  static Color get bg => isLight ? const Color(0xFFF2F4F9) : const Color(0xFF000000);

  // ------------------------------------------------------- immersive media
  // The Media Hub draws over album art, so it keeps a dark canvas with white
  // labels in both themes. A light canvas would hide the text on bright art.
  static Color get mediaCanvas =>
      isLight ? const Color(0xFF141418) : const Color(0xFF0B0B0E);
  static Color get mediaScrimTop => const Color(0x57000000);
  static Color get mediaScrimHigh => const Color(0x0F000000);
  static Color get mediaScrimMid => const Color(0x47000000);
  static Color get mediaScrimLow => const Color(0xB8000000);

  /// Sheets, dialogs and panels that must sit above the ground.
  static Color get surface => isLight ? const Color(0xFFFFFFFF) : const Color(0xFF0A0A0B);
  static Color get surfaceRaised =>
      isLight ? const Color(0xFFEDF1F8) : const Color(0xFF121214);

  /// Legacy aliases used by a few screens (backgrounds of full-screen shells).
  static Color get panel => isLight ? const Color(0xFFFFFFFF) : const Color(0xFF0B0B0C);
  static Color get black => bg;

  // ----------------------------------------------------------------------- ink
  /// Primary foreground (text, icons).
  static Color get fg => isLight ? const Color(0xFF0B0D13) : const Color(0xF0FFFFFF);

  /// Foreground at a given alpha. In light mode the same alpha of black is used,
  /// so "white at 40%" becomes "ink at 40%" and never disappears on white.
  static Color fgA(double alpha) {
    final a = alpha.clamp(0.0, 1.0);
    if (!isLight) return const Color(0xFFFFFFFF).withValues(alpha: a);
    // A little extra weight so hairline borders stay visible on paper.
    final boosted = (a * (a < 0.25 ? 1.6 : 1.15)).clamp(0.0, 1.0);
    return const Color(0xFF0B0D13).withValues(alpha: boosted);
  }

  static Color get ink => fg;
  static Color get ink2 => fgA(0.58);
  static Color get ink3 => fgA(0.34);

  /// Text/icons drawn on top of the accent fill — always white.
  static const Color onAccent = Color(0xFFFFFFFF);

  // --------------------------------------------------------------------- glass
  static Color get hairline => isLight
      ? const Color(0xFF0B0D13).withValues(alpha: 0.10)
      : const Color(0xFFFFFFFF).withValues(alpha: 0.10);

  static Color get specular => isLight
      ? const Color(0xFFFFFFFF).withValues(alpha: 0.95)
      : const Color(0xFFFFFFFF).withValues(alpha: 0.24);

  static Color get rimDark => isLight
      ? const Color(0xFF0B0D13).withValues(alpha: 0.10)
      : const Color(0xFF000000).withValues(alpha: 0.55);

  /// Shadow colour: black in both modes, softer on light ground.
  static Color shadowA(double alpha) {
    final a = isLight ? alpha * 0.45 : alpha;
    return const Color(0xFF000000).withValues(alpha: a.clamp(0.0, 1.0));
  }

  static Color tint([double alpha = 0.16]) => accent.withValues(alpha: alpha);

  /// Glass fill used by tiles, cards and pills.
  static LinearGradient glassGradient({
    Color? tint,
    double strength = 1,
    Alignment begin = Alignment.topLeft,
    Alignment end = Alignment.bottomRight,
  }) {
    if (isLight) {
      final base = const Color(0xFFFFFFFF);
      return LinearGradient(
        begin: begin,
        end: end,
        colors: tint == null
            ? [
                base.withValues(alpha: (0.92 * strength).clamp(0.0, 1.0)),
                base.withValues(alpha: (0.78 * strength).clamp(0.0, 1.0)),
                const Color(0xFFEDF1F8).withValues(alpha: 0.85),
              ]
            : [
                tint.withValues(alpha: 0.20 * strength),
                tint.withValues(alpha: 0.08 * strength),
                base.withValues(alpha: 0.80),
              ],
        stops: const [0.0, 0.55, 1.0],
      );
    }
    return LinearGradient(
      begin: begin,
      end: end,
      colors: tint == null
          ? [
              Colors.white.withValues(alpha: 0.055 * strength),
              Colors.white.withValues(alpha: 0.020 * strength),
              Colors.white.withValues(alpha: 0.008),
            ]
          : [
              tint.withValues(alpha: 0.16 * strength),
              tint.withValues(alpha: 0.04 * strength),
              Colors.white.withValues(alpha: 0.02),
            ],
      stops: const [0.0, 0.55, 1.0],
    );
  }

  /// Glass decoration: gradient fill, hairline rim and a soft outer bloom.
  static BoxDecoration glass({
    double radius = 24,
    Color? tint,
    double strength = 1,
    bool rim = true,
    double bloom = 0.18,
  }) {
    return BoxDecoration(
      gradient: glassGradient(tint: tint, strength: strength),
      borderRadius: BorderRadius.circular(radius),
      border: rim ? Border.all(color: hairline, width: 1) : null,
      boxShadow: [
        BoxShadow(
          color: isLight
              ? const Color(0xFF0B0D13).withValues(alpha: bloom * 0.10)
              : (tint ?? Colors.black).withValues(alpha: bloom * 0.35),
          blurRadius: 28,
          spreadRadius: -14,
        ),
        BoxShadow(color: rimDark, blurRadius: 24, spreadRadius: -12),
      ],
    );
  }

  /// Frosted sheet background for dialogs, menus and bottom sheets.
  static BoxDecoration frosted({double radius = 28}) => BoxDecoration(
        color: surface.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: hairline, width: 1),
        boxShadow: [
          BoxShadow(color: rimDark, blurRadius: 40, spreadRadius: -10),
        ],
      );

  // --------------------------------------------------------------------- theme
  static ThemeData get theme => themeFor(_brightness);

  static ThemeData themeFor(Brightness brightness) {
    final light = brightness == Brightness.light;
    final ground = light ? const Color(0xFFF2F4F9) : const Color(0xFF000000);
    final sheet = light ? const Color(0xFFFFFFFF) : const Color(0xFF0A0A0B);
    final primary = light ? const Color(0xFF0B6FE4) : accentDark;
    final ink = light ? const Color(0xFF0B0D13) : const Color(0xFFFFFFFF);

    return ThemeData(
      brightness: brightness,
      useMaterial3: true,
      scaffoldBackgroundColor: ground,
      canvasColor: ground,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: primary,
        onPrimary: Colors.white,
        secondary: primary,
        onSecondary: Colors.white,
        error: light ? dangerDark : danger,
        onError: Colors.white,
        surface: sheet,
        onSurface: ink,
      ),
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: ground,
        surfaceTintColor: Colors.transparent,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          color: ink,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: sheet,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: sheet,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: light ? const Color(0xFF15171C) : const Color(0xFF121214),
        contentTextStyle: const TextStyle(color: Colors.white),
        behavior: SnackBarBehavior.floating,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: primary,
        linearTrackColor: light
            ? const Color(0xFF0B0D13).withValues(alpha: 0.10)
            : const Color(0x1AFFFFFF),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: primary),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: light
            ? const Color(0xFF0B0D13).withValues(alpha: 0.08)
            : const Color(0x1AFFFFFF),
        thickness: 1,
      ),
    );
  }
}
