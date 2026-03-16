import 'package:flutter/material.dart';

class AppTheme {
  // Color palette (Noche profunda)
  static const Color primaryColor = Color(0xFF7F77DD);
  static const Color accentColor = Color(0xFFD85A30);
  static const Color accentSoft = Color(0xFFF0997B);
  static const Color darkBg = Color(0xFF0D0D1A);
  static const Color darkSurface = Color(0xFF1A1433);
  static const Color darkCard = Color(0xFF1A1433);
  static const Color lightBg = Color(0xFFF5F5FF);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color textColor = Color(0xFFE8E4FF);

  static ThemeData get darkTheme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: const ColorScheme.dark(
          primary: primaryColor,
          secondary: accentColor,
          surface: darkSurface,
          onPrimary: Colors.white,
          onSecondary: Colors.white,
          onSurface: textColor,
        ),
        scaffoldBackgroundColor: darkBg,
        cardColor: darkCard,
        fontFamily: 'Poppins',
        textTheme: _buildTextTheme(textColor),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          iconTheme: IconThemeData(color: textColor),
          titleTextStyle: TextStyle(
            color: textColor,
            fontSize: 22,
            fontWeight: FontWeight.bold,
            fontFamily: 'Poppins',
          ),
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: darkSurface,
          selectedItemColor: primaryColor,
          unselectedItemColor: Color(0x80E8E4FF),
          type: BottomNavigationBarType.fixed,
          elevation: 0,
        ),
        sliderTheme: SliderThemeData(
          activeTrackColor: primaryColor,
          inactiveTrackColor: Colors.white24,
          thumbColor: primaryColor,
          overlayColor: primaryColor.withValues(alpha: 0.2),
          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
          trackHeight: 3,
        ),
        iconTheme: const IconThemeData(color: Colors.white70),
        dividerColor: Colors.white12,
      );

  static ThemeData get lightTheme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: const ColorScheme.light(
          primary: primaryColor,
          secondary: accentColor,
          surface: lightSurface,
          onPrimary: Colors.white,
          onSecondary: Colors.white,
          onSurface: Color(0xFF1A1A2E),
        ),
        scaffoldBackgroundColor: lightBg,
        cardColor: lightSurface,
        fontFamily: 'Poppins',
        textTheme: _buildTextTheme(const Color(0xFF1A1A2E)),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          iconTheme: IconThemeData(color: Color(0xFF1A1A2E)),
          titleTextStyle: TextStyle(
            color: Color(0xFF1A1A2E),
            fontSize: 22,
            fontWeight: FontWeight.bold,
            fontFamily: 'Poppins',
          ),
        ),
        sliderTheme: SliderThemeData(
          activeTrackColor: primaryColor,
          inactiveTrackColor: Colors.black12,
          thumbColor: primaryColor,
          overlayColor: primaryColor.withValues(alpha: 0.2),
          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
          trackHeight: 3,
        ),
        iconTheme: const IconThemeData(color: Color(0xFF1A1A2E)),
        dividerColor: Colors.black12,
      );

  static TextTheme _buildTextTheme(Color color) => TextTheme(
        displayLarge: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: color,
            fontFamily: 'Poppins'),
        displayMedium: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: color,
            fontFamily: 'Poppins'),
        headlineLarge: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
            fontFamily: 'Poppins'),
        headlineMedium: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: color,
            fontFamily: 'Poppins'),
        titleLarge: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: color,
            fontFamily: 'Poppins'),
        titleMedium: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: color,
            fontFamily: 'Poppins'),
        bodyLarge: TextStyle(
            fontSize: 16, color: color.withValues(alpha: 0.87), fontFamily: 'Poppins'),
        bodyMedium: TextStyle(
            fontSize: 14, color: color.withValues(alpha: 0.7), fontFamily: 'Poppins'),
        bodySmall: TextStyle(
            fontSize: 12, color: color.withValues(alpha: 0.54), fontFamily: 'Poppins'),
      );
}
