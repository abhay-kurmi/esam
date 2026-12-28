import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class EsamColors {
  // Dark Theme (Default)
  static const bgBase = Color(0xFF0B0D12);
  static const bgSecondary = Color(0xFF151923);
  static const bgCard = Color(0xFF202735);
  static const primary = Color(0xFF8B5CF6);
  static const secondary = Color(0xFF38BDF8);
  static const success = Color(0xFF22C55E);
  static const warning = Color(0xFFF59E0B);
  static const error = Color(0xFFEF4444);
  static const textPrimary = Color(0xFFF1F5F9);
  static const textSecondary = Color(0xFF94A3B8);
  static const borderDark = Color(0xFF2D3748);

  // Light Theme
  static const lightBgBase = Color(0xFFF8FAFC);
  static const lightBgSecondary = Color(0xFFFFFFFF);
  static const lightBgCard = Color(0xFFF1F5F9);
  static const lightTextPrimary = Color(0xFF0F172A);
  static const lightTextSecondary = Color(0xFF475569);
  static const lightBorder = Color(0xFFE2E8F0);
}

class EsamSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
}

class EsamRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
}

class EsamTheme {
  static TextTheme _buildTextTheme(TextTheme base, Color primary, Color secondary) {
    final inter = GoogleFonts.interTextTheme(base);
    return inter.copyWith(
      displayLarge: inter.displayLarge?.copyWith(fontSize: 32, fontWeight: FontWeight.w700, color: primary, letterSpacing: -0.5),
      headlineMedium: inter.headlineMedium?.copyWith(fontSize: 24, fontWeight: FontWeight.w600, color: primary),
      titleLarge: inter.titleLarge?.copyWith(fontSize: 18, fontWeight: FontWeight.w600, color: primary),
      titleMedium: inter.titleMedium?.copyWith(fontSize: 16, fontWeight: FontWeight.w600, color: primary),
      bodyLarge: inter.bodyLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.w400, color: primary, height: 1.5),
      bodyMedium: inter.bodyMedium?.copyWith(fontSize: 14, fontWeight: FontWeight.w400, color: secondary, height: 1.45),
      labelLarge: inter.labelLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.w600, color: primary),
      bodySmall: inter.bodySmall?.copyWith(fontSize: 12, fontWeight: FontWeight.w500, color: secondary),
    );
  }

  static ThemeData darkTheme() {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: EsamColors.bgBase,
      colorScheme: const ColorScheme.dark(
        primary: EsamColors.primary,
        secondary: EsamColors.secondary,
        surface: EsamColors.bgSecondary,
        error: EsamColors.error,
        onPrimary: Colors.white,
        onSurface: EsamColors.textPrimary,
      ),
      cardColor: EsamColors.bgCard,
      dividerColor: EsamColors.borderDark,
      textTheme: _buildTextTheme(base.textTheme, EsamColors.textPrimary, EsamColors.textSecondary),
      appBarTheme: const AppBarTheme(
        backgroundColor: EsamColors.bgBase,
        foregroundColor: EsamColors.textPrimary,
        elevation: 0,
        centerTitle: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: EsamColors.bgSecondary,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(EsamRadius.md),
          borderSide: const BorderSide(color: EsamColors.borderDark),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(EsamRadius.md),
          borderSide: const BorderSide(color: EsamColors.borderDark),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(EsamRadius.md),
          borderSide: const BorderSide(color: EsamColors.primary, width: 1.5),
        ),
      ),
    );
  }

  static ThemeData lightTheme() {
    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: EsamColors.lightBgBase,
      colorScheme: const ColorScheme.light(
        primary: EsamColors.primary,
        secondary: EsamColors.secondary,
        surface: EsamColors.lightBgSecondary,
        error: EsamColors.error,
        onPrimary: Colors.white,
        onSurface: EsamColors.lightTextPrimary,
      ),
      cardColor: EsamColors.lightBgCard,
      dividerColor: EsamColors.lightBorder,
      textTheme: _buildTextTheme(base.textTheme, EsamColors.lightTextPrimary, EsamColors.lightTextSecondary),
      appBarTheme: const AppBarTheme(
        backgroundColor: EsamColors.lightBgBase,
        foregroundColor: EsamColors.lightTextPrimary,
        elevation: 0,
        centerTitle: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: EsamColors.lightBgSecondary,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(EsamRadius.md),
          borderSide: const BorderSide(color: EsamColors.lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(EsamRadius.md),
          borderSide: const BorderSide(color: EsamColors.lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(EsamRadius.md),
          borderSide: const BorderSide(color: EsamColors.primary, width: 1.5),
        ),
      ),
    );
  }
}
