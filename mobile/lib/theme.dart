import 'package:flutter/material.dart';

/// Dark "fintech" theme shared across the app.
class AppColors {
  static const bg = Color(0xFF0B0E14);
  static const elevated = Color(0xFF141925);
  static const elevated2 = Color(0xFF1C2333);
  static const border = Color(0xFF232B3D);
  static const text = Color(0xFFE6E9F0);
  static const textDim = Color(0xFF8B93A7);
  static const textFaint = Color(0xFF5B6378);
  static const accent = Color(0xFF4F8CFF);
  static const up = Color(0xFF2ECC71);
  static const down = Color(0xFFFF5C5C);
  static const warn = Color(0xFFF5A623);

  static Color changeColor(num v) => v >= 0 ? up : down;
}

ThemeData buildTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: const ColorScheme.dark(
      surface: AppColors.bg,
      primary: AppColors.accent,
      secondary: AppColors.accent,
      error: AppColors.down,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.bg,
      elevation: 0,
      centerTitle: false,
      foregroundColor: AppColors.text,
    ),
    cardTheme: CardThemeData(
      color: AppColors.elevated,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      margin: EdgeInsets.zero,
    ),
    textTheme: base.textTheme.apply(
      bodyColor: AppColors.text,
      displayColor: AppColors.text,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.bg,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.accent),
      ),
      labelStyle: const TextStyle(color: AppColors.textDim),
    ),
    dividerColor: AppColors.border,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.accent,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
  );
}

/// A monospace, tabular-figures text style for prices/numbers.
const TextStyle kMono = TextStyle(
  fontFeatures: [FontFeature.tabularFigures()],
  fontFamily: 'monospace',
);
