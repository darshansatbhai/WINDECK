import 'package:flutter/material.dart';

/// WinDeck design tokens — AMOLED black + blue liquid glass.
///
/// One source of truth for the Android app, mirroring `ui/index.html` and
/// `server/desktop_ui.html`: pure black ground, a single blue accent, and
/// glass surfaces built from a hairline rim + specular top edge.
class Wd {
  Wd._();

  // ---------------------------------------------------------------- palette
  /// AMOLED ground. Large areas stay true black so OLED pixels switch off.
  static const Color black = Color(0xFF000000);

  /// Slightly lifted surface for sheets and dialogs that must sit above black.
  static const Color surface = Color(0xFF0A0A0B);
  static const Color surfaceRaised = Color(0xFF121214);

  /// The only accent in the app.
  static const Color accent = Color(0xFF0A84FF);
  static const Color accentLight = Color(0xFF4DA3FF);
  static const Color warning = Color(0xFFE0A100);
  static const Color danger = Color(0xFFFF453A);
  static const Color success = Color(0xFF30D158);

  // ------------------------------------------------------------------- ink
  static const Color ink = Color(0xF0FFFFFF); // 94%
  static const Color ink2 = Color(0x94FFFFFF); // 58%
  static const Color ink3 = Color(0x57FFFFFF); // 34%

  // ----------------------------------------------------------------- glass
  static const Color hairline = Color(0x1AFFFFFF); // 10%
  static const Color specular = Color(0x3DFFFFFF); // 24%
  static const Color rimDark = Color(0x8C000000); // 55%

  static Color tint([double alpha = 0.16]) => accent.withValues(alpha: alpha);

  /// Glass fill used by tiles, cards and pills. Neutral by default: a whisper
  /// of white over black, so surfaces stay AMOLED black and only buttons and
  /// interactive chrome carry the blue accent. Pass [tint] to colour a single
  /// highlighted surface (e.g. an active tile).
  static LinearGradient glassGradient({
    Color? tint,
    double strength = 1,
    Alignment begin = Alignment.topLeft,
    Alignment end = Alignment.bottomRight,
  }) {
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
          color: (tint ?? Colors.black).withValues(alpha: bloom * 0.35),
          blurRadius: 28,
          spreadRadius: -14,
        ),
        const BoxShadow(color: rimDark, blurRadius: 24, spreadRadius: -12),
      ],
    );
  }

  /// Frosted sheet background for dialogs, menus and bottom sheets.
  static BoxDecoration frosted({double radius = 28}) => BoxDecoration(
        color: surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: hairline, width: 1),
        boxShadow: const [
          BoxShadow(color: rimDark, blurRadius: 40, spreadRadius: -10),
        ],
      );

  // ----------------------------------------------------------------- theme
  static ThemeData get theme => ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        scaffoldBackgroundColor: black,
        canvasColor: black,
        colorScheme: const ColorScheme.dark(
          primary: accent,
          onPrimary: Colors.white,
          secondary: accent,
          onSecondary: Colors.white,
          surface: surface,
          onSurface: Colors.white,
          error: danger,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: black,
          surfaceTintColor: Colors.transparent,
          foregroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: surface,
          surfaceTintColor: Colors.transparent,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        ),
        popupMenuTheme: PopupMenuThemeData(
          color: surface,
          surfaceTintColor: Colors.transparent,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        snackBarTheme: const SnackBarThemeData(
          backgroundColor: surfaceRaised,
          contentTextStyle: TextStyle(color: Colors.white),
          behavior: SnackBarBehavior.floating,
        ),
        progressIndicatorTheme: const ProgressIndicatorThemeData(
          color: accent,
          linearTrackColor: Color(0x1AFFFFFF),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: accent),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: accent,
            foregroundColor: Colors.white,
            elevation: 0,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      );
}
