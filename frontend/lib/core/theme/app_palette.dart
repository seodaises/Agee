import 'package:flutter/material.dart';

/// Central brand palette for Âgée.
///
/// Design intent:
/// - A single warm, calm, non-clinical brand identity (teal + amber) shared by
///   both audiences so the product feels like one app.
/// - The palette is then expressed through *two* themes: a high-contrast,
///   large-scale patient theme and a denser, modern caretaker theme.
class AppPalette {
  AppPalette._();

  // Brand core — calm teal signals care/health without feeling clinical.
  static const Color brand = Color(0xFF0E7C7B);
  static const Color brandDark = Color(0xFF0A5B5A);
  static const Color brandLight = Color(0xFF4DA8A6);

  // Warm amber accent — friendly, high visibility for the elderly.
  static const Color accent = Color(0xFFF2A65A);
  static const Color accentDark = Color(0xFFD98836);

  // Safety-critical colours (SOS / escalation). Kept vivid and consistent.
  static const Color sos = Color(0xFFD64545);
  static const Color sosDark = Color(0xFFB83232);
  static const Color success = Color(0xFF2E9E5B);
  static const Color warning = Color(0xFFE8A317);

  // Caretaker-side modern neutrals.
  static const Color ink = Color(0xFF1F2933);
  static const Color slate = Color(0xFF52606D);
  static const Color mist = Color(0xFFF4F6F8);
  static const Color line = Color(0xFFE1E6EB);

  // Patient-side surfaces — warmer, softer than pure white to reduce glare.
  static const Color patientSurface = Color(0xFFFBF9F4);
  static const Color patientCard = Color(0xFFFFFFFF);
  static const Color patientInk = Color(0xFF231F1A);
}
