import 'package:flutter/material.dart';

const green = Color(0xFF174F3C);
const ink = Color(0xFF202D28);
const muted = Color(0xFF66716B);
const sage = Color(0xFFECF2E9);
const canvas = Color(0xFFF8F9F5);
ThemeData appTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: green,
    brightness: brightness,
    primary: dark ? const Color(0xFFA8D9BC) : green,
    surface: dark ? const Color(0xFF17211D) : Colors.white,
  );
  return ThemeData(
    useMaterial3: true,
    visualDensity: VisualDensity.standard,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? const Color(0xFF101813) : canvas,
    fontFamily: 'MengedSans',
    textTheme: TextTheme(
      displayLarge: TextStyle(
        fontSize: 48,
        fontWeight: FontWeight.w700,
        height: 1.12,
        letterSpacing: -1.8,
        color: dark ? Colors.white : ink,
      ),
      headlineLarge: TextStyle(
        fontSize: 36,
        fontWeight: FontWeight.w700,
        height: 1.2,
        letterSpacing: -1.1,
        color: dark ? Colors.white : ink,
      ),
      headlineMedium: TextStyle(
        fontSize: 27,
        fontWeight: FontWeight.w700,
        height: 1.3,
        letterSpacing: -.6,
        color: dark ? Colors.white : ink,
      ),
      titleLarge: TextStyle(
        fontSize: 21,
        fontWeight: FontWeight.w700,
        letterSpacing: -.3,
        color: dark ? Colors.white : ink,
      ),
      titleMedium: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.45,
      ),
      bodyLarge: const TextStyle(fontSize: 17, height: 1.6),
      bodyMedium: const TextStyle(fontSize: 15, height: 1.6),
      bodySmall: TextStyle(
        fontSize: 13,
        height: 1.6,
        color: dark ? const Color(0xFFB2C0B7) : muted,
      ),
    ),
    dividerColor: dark ? const Color(0xFF34453A) : const Color(0xFFE5E8E0),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0xFF17211D) : Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: dark ? const Color(0xFF53675A) : const Color(0xFFD8DED5),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: dark ? const Color(0xFF53675A) : const Color(0xFFD8DED5),
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 56),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
        textStyle: const TextStyle(
          fontFamily: 'MengedSans',
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 52),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}
