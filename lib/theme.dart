import 'package:flutter/material.dart';

class AppTheme {
  static const Color background = Color(0xFF0D0D0D);
  static const Color surface = Color(0xFF1C1C1E);
  static const Color surfaceElevated = Color(0xFF2C2C2E);
  static const Color primary = Color(0xFFF5C842);
  static const Color onPrimary = Color(0xFF0D0D0D);
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFF8E8E93);
  static const Color success = Color(0xFF34C759);
  static const Color danger = Color(0xFFFF3B30);
  static const Color geminiBlue = Color(0xFF64D2FF);
  static const Color yoloGreen = Color(0xFF30D158);

  static ThemeData get darkTheme => ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: background,
        colorScheme: const ColorScheme.dark(
          primary: primary,
          onPrimary: onPrimary,
          surface: surface,
          onSurface: textPrimary,
        ),
        textTheme: const TextTheme(
          displayLarge: TextStyle(
              fontSize: 48,
              fontWeight: FontWeight.bold,
              color: textPrimary,
              letterSpacing: -1),
          headlineLarge: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: textPrimary),
          headlineMedium: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              color: textPrimary),
          bodyLarge: TextStyle(
              fontSize: 20, color: textPrimary, height: 1.5),
          bodyMedium: TextStyle(
              fontSize: 16, color: textSecondary, height: 1.5),
          labelLarge: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: onPrimary,
              letterSpacing: 0.3),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: onPrimary,
            minimumSize: const Size.fromHeight(68),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18)),
            textStyle: const TextStyle(
                fontSize: 20, fontWeight: FontWeight.bold),
            elevation: 0,
          ),
        ),
        cardTheme: CardThemeData(
          color: surface,
          elevation: 0,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16)),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: background,
          foregroundColor: textPrimary,
          elevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: textPrimary),
        ),
        sliderTheme: const SliderThemeData(
          activeTrackColor: primary,
          inactiveTrackColor: surfaceElevated,
          thumbColor: primary,
          overlayColor: Color(0x33F5C842),
        ),
        dividerTheme: const DividerThemeData(
          color: surfaceElevated,
          thickness: 1,
        ),
      );
}
