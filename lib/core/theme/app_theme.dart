import 'package:flutter/material.dart';

class AppTheme {
  static const Color primaryPurple = Color(0xFF7046B8);
  static const Color softPurple = Color(0xFFA78BFA);
  static const Color lavenderBackground = Color(0xFFF5F0FF);
  static const Color white = Color(0xFFFFFFFF);
  static const Color darkText = Color(0xFF282033);

  static ThemeData get light {
    return ThemeData(
      useMaterial3: true,

      scaffoldBackgroundColor: lavenderBackground,

      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryPurple,
        brightness: Brightness.light,
        primary: primaryPurple,
        secondary: softPurple,
        surface: white,
      ),

      appBarTheme: const AppBarTheme(
        backgroundColor: white,
        foregroundColor: darkText,
        centerTitle: false,
        elevation: 0,
      ),

      cardTheme: const CardThemeData(
        color: white,
        elevation: 0,
        margin: EdgeInsets.zero,
      ),

      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: white,
        indicatorColor: lavenderBackground,
        elevation: 0,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryPurple,
          foregroundColor: white,
          minimumSize: const Size(double.infinity, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}
