import 'package:flutter/material.dart';

class VaultColors {
  static const emerald = Color(0xFF10F5B8);
  static const cyanPulse = Color(0xFF28E1FF);
  static const violet = Color(0xFF9D5CFF);
  static const magenta = Color(0xFFF45BDB);
  static const coral = Color(0xFFFF5C77);
  static const amber = Color(0xFFFFAA4C);
  static const gold = Color(0xFFFFD15C);
  static const ice = Color(0xFFF0F9FF);
  static const mint = Color(0xFFB7FFE9);
  static const slateLight = Color(0xFF9AB4D6);
  static const glass = Color(0xFF0F1C33);
  static const panel = Color(0xFF0A1426);
  static const voidBg = Color(0xFF050A14);
}

ThemeData buildVaultTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: VaultColors.voidBg,
    colorScheme: const ColorScheme.dark(
      primary: VaultColors.emerald,
      secondary: VaultColors.violet,
      tertiary: VaultColors.coral,
      surface: VaultColors.panel,
      error: VaultColors.coral,
      onPrimary: VaultColors.voidBg,
      onSecondary: VaultColors.ice,
      onSurface: VaultColors.ice,
    ),
    textTheme: base.textTheme
        .apply(
          fontFamily: 'Nunito',
          bodyColor: VaultColors.ice,
          displayColor: VaultColors.ice,
        )
        .copyWith(
          headlineLarge: const TextStyle(
            fontFamily: 'Fredoka',
            fontWeight: FontWeight.w700,
            color: VaultColors.ice,
            letterSpacing: -0.3,
          ),
          headlineMedium: const TextStyle(
            fontFamily: 'Fredoka',
            fontWeight: FontWeight.w700,
            color: VaultColors.ice,
            letterSpacing: -0.2,
          ),
          headlineSmall: const TextStyle(
            fontFamily: 'Fredoka',
            fontWeight: FontWeight.w600,
            color: VaultColors.ice,
          ),
          titleLarge: const TextStyle(
            fontFamily: 'Fredoka',
            fontWeight: FontWeight.w600,
            color: VaultColors.ice,
          ),
          titleMedium: const TextStyle(
            fontFamily: 'Fredoka',
            fontWeight: FontWeight.w600,
            color: VaultColors.ice,
          ),
        ),
    cardTheme: CardThemeData(
      color: VaultColors.glass.withValues(alpha: 0.82),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          color: VaultColors.emerald.withValues(alpha: 0.24),
        ),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: VaultColors.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(
          color: VaultColors.emerald.withValues(alpha: 0.35),
        ),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: VaultColors.emerald,
        foregroundColor: VaultColors.voidBg,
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
        foregroundColor: VaultColors.mint,
        side: BorderSide(
          color: VaultColors.emerald.withValues(alpha: 0.55),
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
      backgroundColor: VaultColors.glass,
      contentTextStyle: const TextStyle(
        fontFamily: 'Nunito',
        fontWeight: FontWeight.w700,
        color: VaultColors.ice,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: VaultColors.emerald.withValues(alpha: 0.35),
        ),
      ),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
