import 'package:flutter/material.dart';

class AppTheme {
  // Primary color
  static const Color primaryColor = Colors.teal;

  // Text theme with ElMessiri font
  static TextTheme _buildTextTheme(TextTheme base) {
    return base.copyWith(
      displayLarge: base.displayLarge!.copyWith(
        fontFamily: 'ElMessiri',
        color: Colors.black87,
      ),
      displayMedium: base.displayMedium!.copyWith(
        fontFamily: 'ElMessiri',
        color: Colors.black87,
      ),
      displaySmall: base.displaySmall!.copyWith(
        fontFamily: 'ElMessiri',
        color: Colors.black87,
      ),
      headlineMedium: base.headlineMedium!.copyWith(
        fontFamily: 'ElMessiri',
        color: Colors.black87,
      ),
      headlineSmall: base.headlineSmall!.copyWith(
        fontFamily: 'ElMessiri',
        color: Colors.black87,
      ),
      titleLarge: base.titleLarge!.copyWith(
        fontFamily: 'ElMessiri',
        color: Colors.black87,
        fontWeight: FontWeight.bold,
      ),
      bodyLarge: base.bodyLarge!.copyWith(
        fontFamily: 'ElMessiri',
        color: Colors.black87,
      ),
      bodyMedium: base.bodyMedium!.copyWith(
        fontFamily: 'ElMessiri',
        color: Colors.black87,
      ),
      titleMedium: base.titleMedium!.copyWith(
        fontFamily: 'ElMessiri',
        color: Colors.black87,
      ),
      titleSmall: base.titleSmall!.copyWith(
        fontFamily: 'ElMessiri',
        color: Colors.black87,
      ),
      labelLarge: base.labelLarge!.copyWith(
        fontFamily: 'ElMessiri',
        color: Colors.white,
      ),
    );
  }

  // Generate a color based on a string input (for automatic color generation)
  static Color generateColor(String input) {
    int hash = 0;
    for (int i = 0; i < input.length; i++) {
      hash = input.codeUnitAt(i) + ((hash << 5) - hash);
    }

    // Generate a color with good contrast
    final hue = (hash.abs() % 360).toDouble();
    return HSLColor.fromAHSL(1.0, hue, 0.7, 0.6).toColor();
  }

  // Light theme
  static ThemeData lightTheme() {
    final ThemeData base = ThemeData.light();

    return base.copyWith(
      primaryColor: primaryColor,
      colorScheme: const ColorScheme.light(
        primary: primaryColor,
        secondary: primaryColor,
        surface: Colors.white,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: Colors.black87,
      ),
      scaffoldBackgroundColor: Colors.white,
      appBarTheme: const AppBarTheme(
        color: primaryColor,
        iconTheme: IconThemeData(color: Colors.white),
        titleTextStyle: TextStyle(
          fontFamily: 'ElMessiri',
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
        elevation: 0,
      ),
      iconTheme: const IconThemeData(color: Colors.white),
      textTheme: _buildTextTheme(base.textTheme),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          textStyle: const TextStyle(
            fontFamily: 'ElMessiri',
            fontWeight: FontWeight.bold,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8.0),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
      cardTheme: CardThemeData(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.0),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8.0),
          borderSide: const BorderSide(color: Colors.grey),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8.0),
          borderSide: const BorderSide(color: Colors.grey),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8.0),
          borderSide: const BorderSide(color: primaryColor, width: 2.0),
        ),
        labelStyle: const TextStyle(
          fontFamily: 'ElMessiri',
          color: Colors.grey,
        ),
      ),
    );
  }

  // Dark theme (optional)
  static ThemeData darkTheme() {
    final ThemeData base = ThemeData.dark();

    return base.copyWith(
      primaryColor: primaryColor,
      colorScheme: const ColorScheme.dark(
        primary: primaryColor,
        secondary: primaryColor,
        surface: Color(0xFF121212),
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: Colors.white,
      ),
      scaffoldBackgroundColor: const Color(0xFF121212),
      appBarTheme: const AppBarTheme(
        color: primaryColor,
        iconTheme: IconThemeData(color: Colors.white),
        titleTextStyle: TextStyle(
          fontFamily: 'ElMessiri',
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
        elevation: 0,
      ),
      iconTheme: const IconThemeData(color: Colors.white),
      textTheme: _buildTextTheme(
        base.textTheme,
      ).apply(bodyColor: Colors.white, displayColor: Colors.white),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          textStyle: const TextStyle(
            fontFamily: 'ElMessiri',
            fontWeight: FontWeight.bold,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8.0),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
      cardTheme: CardThemeData(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.0),
        ),
        color: const Color(0xFF1E1E1E),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8.0),
          borderSide: const BorderSide(color: Colors.grey),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8.0),
          borderSide: const BorderSide(color: Colors.grey),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8.0),
          borderSide: const BorderSide(color: primaryColor, width: 2.0),
        ),
        labelStyle: const TextStyle(
          fontFamily: 'ElMessiri',
          color: Colors.grey,
        ),
        hintStyle: const TextStyle(color: Colors.grey),
      ),
    );
  }
}
