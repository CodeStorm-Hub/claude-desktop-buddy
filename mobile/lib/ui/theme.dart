import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Desk-pet visual language: mossy greens, warm lamp amber — not purple/cream AI defaults.
abstract final class BuddyTheme {
  static const moss = Color(0xFF1B3A2F);
  static const mossDeep = Color(0xFF0C1F18);
  static const leaf = Color(0xFF3D7A5C);
  static const mist = Color(0xFFB7D4C5);
  static const amber = Color(0xFFE0A84A);
  static const amberSoft = Color(0xFFFFD89A);
  static const ink = Color(0xFFE8F2EC);
  static const danger = Color(0xFFD96B5C);
  static const ok = Color(0xFF6FBF8C);

  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: mossDeep,
      colorScheme: const ColorScheme.dark(
        primary: amber,
        secondary: leaf,
        surface: moss,
        error: danger,
        onPrimary: mossDeep,
        onSecondary: mist,
        onSurface: Color(0xFFE8F2EC),
      ),
    );
    return base.copyWith(
      textTheme: GoogleFonts.literataTextTheme(base.textTheme).apply(
        bodyColor: const Color(0xFFE8F2EC),
        displayColor: const Color(0xFFE8F2EC),
      ),
      primaryTextTheme: GoogleFonts.syneTextTheme(base.primaryTextTheme),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: GoogleFonts.syne(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: const Color(0xFFE8F2EC),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: amber,
          foregroundColor: mossDeep,
          textStyle: GoogleFonts.syne(fontWeight: FontWeight.w700, fontSize: 16),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: mist,
          side: const BorderSide(color: mist, width: 1.4),
          textStyle: GoogleFonts.syne(fontWeight: FontWeight.w600, fontSize: 16),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }
}
