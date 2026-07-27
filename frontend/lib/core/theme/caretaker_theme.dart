import 'package:flutter/material.dart';
import 'app_palette.dart';

/// Caretaker theme.
///
/// Design rationale: a modern, professional Material 3 surface aimed at a
/// younger/tech-comfortable audience. Denser layout, standard type scale,
/// crisp cards and neutral greys let a caretaker scan many patients, alerts
/// and adherence stats at a glance — the opposite optimisation from the
/// patient theme.
class CaretakerTheme {
  CaretakerTheme._();

  static ThemeData build() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppPalette.brand,
      primary: AppPalette.brand,
      secondary: AppPalette.brandDark,
      surface: Colors.white,
      error: AppPalette.sos,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppPalette.mist,
      textTheme: const TextTheme(
        headlineMedium: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: AppPalette.ink),
        titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppPalette.ink),
        titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppPalette.ink),
        bodyLarge: TextStyle(fontSize: 15, color: AppPalette.ink, height: 1.4),
        bodyMedium: TextStyle(fontSize: 14, color: AppPalette.slate, height: 1.4),
        labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppPalette.line),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          backgroundColor: AppPalette.brand,
          foregroundColor: Colors.white,
          elevation: 0,
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          foregroundColor: AppPalette.brandDark,
          side: const BorderSide(color: AppPalette.line),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppPalette.mist,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: const TextStyle(fontSize: 15, color: AppPalette.slate),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppPalette.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppPalette.brand, width: 2),
        ),
      ),
    );
  }
}
