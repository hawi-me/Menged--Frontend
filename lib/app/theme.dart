import 'package:flutter/material.dart';

const green = Color(0xFF0E6B50);
const greenDeep = Color(0xFF083D2F);
const mint = Color(0xFF3DDC97);
const amber = Color(0xFFFFB547);
const ink = Color(0xFF13201B);
const muted = Color(0xFF5F6D66);
const sage = Color(0xFFE6F4EC);
const canvas = Color(0xFFF4F7F5);

const brandGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF14936C), green, greenDeep],
);

ThemeData appTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final surface = dark ? const Color(0xFF141F1A) : Colors.white;
  final line = dark ? const Color(0xFF2A3A32) : const Color(0xFFE3EAE6);
  final scheme = ColorScheme.fromSeed(
    seedColor: green,
    brightness: brightness,
    primary: dark ? const Color(0xFF7BE3B5) : green,
    onPrimary: dark ? greenDeep : Colors.white,
    secondary: dark ? mint : const Color(0xFF14936C),
    tertiary: amber,
    surface: surface,
  );
  final text = dark ? Colors.white : ink;
  return ThemeData(
    useMaterial3: true,
    visualDensity: VisualDensity.standard,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? const Color(0xFF0B1210) : canvas,
    fontFamily: 'MengedSans',
    splashFactory: InkSparkle.splashFactory,
    textTheme: TextTheme(
      displayLarge: TextStyle(
        fontSize: 52,
        fontWeight: FontWeight.w700,
        height: 1.08,
        letterSpacing: -2,
        color: text,
      ),
      headlineLarge: TextStyle(
        fontSize: 36,
        fontWeight: FontWeight.w700,
        height: 1.15,
        letterSpacing: -1.2,
        color: text,
      ),
      headlineMedium: TextStyle(
        fontSize: 27,
        fontWeight: FontWeight.w700,
        height: 1.25,
        letterSpacing: -.7,
        color: text,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -.3,
        color: text,
      ),
      titleMedium: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.4,
      ),
      bodyLarge: const TextStyle(fontSize: 17, height: 1.6),
      bodyMedium: const TextStyle(fontSize: 15, height: 1.6),
      bodySmall: TextStyle(
        fontSize: 13,
        height: 1.55,
        color: dark ? const Color(0xFFA9BAB1) : muted,
      ),
    ),
    dividerColor: line,
    dividerTheme: DividerThemeData(color: line, space: 1),
    cardTheme: CardThemeData(
      color: surface,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0xFF1B2923) : const Color(0xFFF1F6F3),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.transparent),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.error, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 58),
        padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 18),
        elevation: 0,
        textStyle: const TextStyle(
          fontFamily: 'MengedSans',
          fontSize: 16,
          fontWeight: FontWeight.w700,
          letterSpacing: .2,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 52),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        side: BorderSide(color: line, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 72,
      elevation: 0,
      backgroundColor: surface,
      indicatorColor: dark ? const Color(0xFF1F3A2F) : sage,
      indicatorShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontFamily: 'MengedSans',
          fontSize: 12,
          fontWeight: s.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
        ),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    switchTheme: SwitchThemeData(
      thumbIcon: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? const Icon(Icons.check_rounded, size: 14)
            : null,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? const Color(0xFF223229) : ink,
      contentTextStyle: const TextStyle(
        fontFamily: 'MengedSans',
        color: Colors.white,
        fontSize: 14,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()},
    ),
  );
}
