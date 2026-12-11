import 'package:flutter/material.dart';

class AppTheme {
  // Change this one color to re-theme the whole app.
  static const Color seed = Color(0xFF6C5CE7);

  static ThemeData light() {
    final scheme =
        ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.light)
            .copyWith(surface: Colors.white);
    return _build(scheme, const Color(0xFFF4F3FA));
  }

  static ThemeData dark() {
    final scheme =
        ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.dark)
            .copyWith(surface: const Color(0xFF1F1D2B));
    return _build(scheme, const Color(0xFF14131C));
  }

  static ThemeData _build(ColorScheme scheme, Color background) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    );
  }
}