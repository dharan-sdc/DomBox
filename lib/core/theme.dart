import 'package:flutter/material.dart';

ThemeData buildTheme() {
  // Seed color for Material 3 dynamic color scheme
  const seed = Color(0xFF4F46E5); // Indigo-ish
  final colorScheme = ColorScheme.fromSeed(seedColor: seed);

  return ThemeData(
    colorScheme: colorScheme,
    useMaterial3: true,

    // AppBar style
    appBarTheme: AppBarTheme(
      backgroundColor: colorScheme.surface,
      foregroundColor: colorScheme.onSurface,
      centerTitle: true,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: colorScheme.onSurface,
        fontSize: 20,
        fontWeight: FontWeight.w600,
      ),
      iconTheme: IconThemeData(color: colorScheme.onSurface),
    ),

    // TextTheme
    textTheme: TextTheme(
      displayLarge: TextStyle(color: colorScheme.onBackground),
      displayMedium: TextStyle(color: colorScheme.onBackground),
      displaySmall: TextStyle(color: colorScheme.onBackground),
      bodyLarge: TextStyle(color: colorScheme.onBackground),
      bodyMedium: TextStyle(color: colorScheme.onBackground),
      bodySmall: TextStyle(color: colorScheme.onBackground),
      titleLarge: TextStyle(
          color: colorScheme.onBackground, fontWeight: FontWeight.w600),
      titleMedium: TextStyle(
          color: colorScheme.onBackground, fontWeight: FontWeight.w500),
      titleSmall: TextStyle(
          color: colorScheme.onBackground, fontWeight: FontWeight.w400),
    ),

    // CardTheme
    cardTheme: CardThemeData(
      elevation: 1,
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      color: colorScheme.surface,
      shadowColor: Colors.black.withOpacity(0.1),
    ),

    // Input fields
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(width: 2),
      ),
      contentPadding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
    ),

    // Elevated buttons
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
      ),
    ),

    // Outlined buttons
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: colorScheme.primary,
        side: BorderSide(color: colorScheme.primary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
      ),
    ),

    // Floating Action Button
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: colorScheme.primary,
      foregroundColor: colorScheme.onPrimary,
      elevation: 4,
    ),
  );
}
