import 'package:flutter/material.dart';

class AppTheme {
  static const Color bg = Color(0xFFF6F2E8);
  static const Color panel = Color(0xFFFFFAF0);
  static const Color green = Color(0xFF2F5736);
  static const Color muted = Color(0xFF6D6A60);
  static const Color border = Color(0xFFE2DAC8);
  static const Color danger = Color(0xFFB93A30);

  static ThemeData get light {
    final scheme =
        ColorScheme.fromSeed(seedColor: green, brightness: Brightness.light);
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      useMaterial3: true,
      appBarTheme: const AppBarTheme(
        backgroundColor: bg,
        elevation: 0,
        foregroundColor: green,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: green,
          fontSize: 22,
          fontWeight: FontWeight.w800,
        ),
      ),
      navigationDrawerTheme: NavigationDrawerThemeData(
        backgroundColor: panel,
        indicatorColor: green.withValues(alpha: 0.12),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: green,
          foregroundColor: Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: green,
          side: const BorderSide(color: border),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      cardTheme: CardThemeData(
        color: panel,
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: border),
        ),
      ),
      dividerTheme: const DividerThemeData(color: border, thickness: 1),
      textTheme: TextTheme(
        titleLarge:
            TextStyle(color: scheme.onSurface, fontWeight: FontWeight.w800),
        titleMedium:
            TextStyle(color: scheme.onSurface, fontWeight: FontWeight.w700),
        bodyMedium: TextStyle(color: scheme.onSurface.withValues(alpha: 0.84)),
      ),
    );
  }
}
