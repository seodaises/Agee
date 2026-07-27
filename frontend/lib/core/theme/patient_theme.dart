import 'package:flutter/material.dart';
import 'app_palette.dart';

/// Patient (elderly) theme.
///
/// Accessibility rationale (defendable design choices):
/// - Base body text is 20sp, headings 30sp+ — comfortably above the 16sp
///   default, reducing the need to zoom for age-related low vision.
/// - Minimum interactive height is 72dp (see [PatientTheme.minTouchTarget]) —
///   well above Material's 48dp, accommodating reduced motor precision/tremor.
/// - High-contrast ink on warm off-white surface reduces glare while keeping
///   contrast ratios high (WCAG AA/AAA for large text).
/// - Rounded, generously padded components lower cognitive load.
class PatientTheme {
  PatientTheme._();

  /// Elderly-friendly minimum touch target (Material default is 48dp).
  static const double minTouchTarget = 72;

  static ThemeData build() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppPalette.brand,
      primary: AppPalette.brand,
      secondary: AppPalette.accent,
      surface: AppPalette.patientSurface,
      error: AppPalette.sos,
      brightness: Brightness.light,
    );

    const textColor = AppPalette.patientInk;

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppPalette.patientSurface,
      splashFactory: InkRipple.splashFactory,

      // Larger, higher-contrast type ramp tuned for aging eyes.
      textTheme: const TextTheme(
        displaySmall: TextStyle(fontSize: 40, fontWeight: FontWeight.w800, color: textColor, height: 1.15),
        headlineLarge: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: textColor),
        headlineMedium: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, color: textColor),
        titleLarge: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: textColor),
        titleMedium: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: textColor),
        bodyLarge: TextStyle(fontSize: 22, height: 1.4, color: textColor),
        bodyMedium: TextStyle(fontSize: 20, height: 1.4, color: textColor),
        labelLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
      ),

      cardTheme: CardThemeData(
        color: AppPalette.patientCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: Color(0xFFEDE6D8)),
        ),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(minTouchTarget),
          backgroundColor: AppPalette.brand,
          foregroundColor: Colors.white,
          textStyle: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(minTouchTarget),
          foregroundColor: AppPalette.brandDark,
          textStyle: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          side: const BorderSide(color: AppPalette.brand, width: 2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
        hintStyle: const TextStyle(fontSize: 20, color: AppPalette.slate),
        labelStyle: const TextStyle(fontSize: 20, color: textColor),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFD9D0BF), width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppPalette.brand, width: 2.5),
        ),
      ),
    );
  }
}
