
import 'package:flutter/material.dart';

/// Application colors used throughout the app.
/// These values were chosen to approximate the purple→orange gradient
/// illustrated in the provided screenshot. You can adjust these
/// constants later for closer matching.
class AppColors {
  static const Color gradientStart = Color(0xFF8E24AA); // Deep purple
  static const Color gradientEnd = Color(0xFFFF7043);   // Vibrant orange
  // Updated colours inspired by the latest dashboard screenshots.
  // A very light neutral for scaffolds and a soft pink for cards
  // give the UI a modern, airy feel.
  static const Color backgroundLight = Color(0xFFF7F9FA);
  static const Color cardBackground = Color(0xFFFBEFF8);
}

/// Centralized theme definitions for light and dark modes.
///
/// The light theme uses a warm gradient seed for the color scheme,
/// pill‑shaped buttons, and subtle input decorations.  The dark theme
/// mirrors these definitions while adjusting background colors for
/// better contrast.
class AppTheme {
  static ThemeData get light {
    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.gradientStart,
        brightness: Brightness.light,
      ).copyWith(
        primary: AppColors.gradientStart,
        secondary: AppColors.gradientEnd,
      ),
      scaffoldBackgroundColor: AppColors.backgroundLight,
      cardColor: AppColors.cardBackground,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.cardBackground,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppColors.gradientStart),
        ),
        prefixIconColor: AppColors.gradientStart,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ButtonStyle(
          shape: MaterialStateProperty.all(const StadiumBorder()),
          padding: MaterialStateProperty.all(
            const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          ),
          backgroundColor: MaterialStateProperty.resolveWith((states) {
            return AppColors.gradientStart;
          }),
          foregroundColor: MaterialStateProperty.all(Colors.white),
        ),
      ),
    );
  }

  static ThemeData get dark {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      colorScheme: base.colorScheme.copyWith(
        primary: AppColors.gradientStart,
        secondary: AppColors.gradientEnd,
      ),
      scaffoldBackgroundColor: Colors.grey[900],
      cardColor: Colors.grey[850],
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.grey[800],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey.shade700),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppColors.gradientStart),
        ),
        prefixIconColor: AppColors.gradientStart,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ButtonStyle(
          shape: MaterialStateProperty.all(const StadiumBorder()),
          padding: MaterialStateProperty.all(
            const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          ),
          backgroundColor: MaterialStateProperty.resolveWith((states) {
            return AppColors.gradientStart;
          }),
          foregroundColor: MaterialStateProperty.all(Colors.white),
        ),
      ),
    );
  }
}
