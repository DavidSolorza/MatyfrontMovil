import 'package:flutter/material.dart';

class AppThemes {
  static const Color brandTeal = Color(0xFF0F766E);
  static const Color canvasLight = Color(0xFFF8FAFC);
  static const Color abuelaCream = Color(0xFFFFFDF7);

  static ThemeData get themeCuidadora => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: brandTeal,
          brightness: Brightness.light,
          surface: Colors.white,
        ),
        scaffoldBackgroundColor: canvasLight,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Color(0xFF0F172A),
          elevation: 0,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: canvasLight,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
          ),
        ),
      );

  static ThemeData get themeAbuela => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFB45309),
          brightness: Brightness.light,
          surface: Colors.white,
        ),
        scaffoldBackgroundColor: abuelaCream,
        textTheme: const TextTheme(
          headlineMedium: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
          titleLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
          bodyLarge: TextStyle(fontSize: 20, color: Color(0xFF1E293B)),
        ),
      );
}
