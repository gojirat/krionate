import 'package:flutter/material.dart';

class GlimmerColors {
  static const cyanBright = Color(0xFF2AF5D2);
  static const oceanMid = Color(0xFF0A6FA8);
  static const oceanBlue = Color(0xFF1058A8);
  static const oceanDeep = Color(0xFF0B356B);
  static const trench = Color(0xFF0B2347);
  static const abyss = Color(0xFF061226);
  static const surfaceGlass = Color(0xFF102A52);
  static const violet = Color(0xFF9B6BFF);
  static const magenta = Color(0xFFE05FD8);
  static const coral = Color(0xFFFF6B5B);
  static const amber = Color(0xFFFFA057);
  static const gold = Color(0xFFFFD15C);
  static const ice = Color(0xFFF1FBFF);
  static const foam = Color(0xFFC2F8F4);
  static const sky = Color(0xFF9CC8F2);
}

ThemeData buildGlimmerTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: GlimmerColors.abyss,
    colorScheme: const ColorScheme.dark(
      primary: GlimmerColors.cyanBright,
      secondary: GlimmerColors.gold,
      tertiary: GlimmerColors.coral,
      surface: GlimmerColors.trench,
      error: GlimmerColors.coral,
      onPrimary: GlimmerColors.abyss,
      onSecondary: GlimmerColors.abyss,
      onSurface: GlimmerColors.ice,
    ),
    textTheme: base.textTheme
        .apply(
          fontFamily: 'Nunito',
          bodyColor: GlimmerColors.ice,
          displayColor: GlimmerColors.ice,
        )
        .copyWith(
          headlineLarge: const TextStyle(
            fontFamily: 'Fredoka',
            fontWeight: FontWeight.w700,
            color: GlimmerColors.ice,
            letterSpacing: -0.3,
          ),
          headlineMedium: const TextStyle(
            fontFamily: 'Fredoka',
            fontWeight: FontWeight.w700,
            color: GlimmerColors.ice,
            letterSpacing: -0.2,
          ),
          headlineSmall: const TextStyle(
            fontFamily: 'Fredoka',
            fontWeight: FontWeight.w600,
            color: GlimmerColors.ice,
          ),
          titleLarge: const TextStyle(
            fontFamily: 'Fredoka',
            fontWeight: FontWeight.w600,
            color: GlimmerColors.ice,
          ),
          titleMedium: const TextStyle(
            fontFamily: 'Fredoka',
            fontWeight: FontWeight.w600,
            color: GlimmerColors.ice,
          ),
        ),
    cardTheme: CardThemeData(
      color: GlimmerColors.surfaceGlass.withValues(alpha: 0.78),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          color: GlimmerColors.cyanBright.withValues(alpha: 0.24),
        ),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: GlimmerColors.trench,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(
          color: GlimmerColors.cyanBright.withValues(alpha: 0.35),
        ),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: GlimmerColors.cyanBright,
        foregroundColor: GlimmerColors.abyss,
        elevation: 0,
        textStyle: const TextStyle(
          fontFamily: 'Fredoka',
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: GlimmerColors.foam,
        side: BorderSide(
          color: GlimmerColors.cyanBright.withValues(alpha: 0.55),
          width: 1.4,
        ),
        textStyle: const TextStyle(
          fontFamily: 'Fredoka',
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: GlimmerColors.surfaceGlass,
      contentTextStyle: const TextStyle(
        fontFamily: 'Nunito',
        fontWeight: FontWeight.w700,
        color: GlimmerColors.ice,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: GlimmerColors.cyanBright.withValues(alpha: 0.35),
        ),
      ),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
