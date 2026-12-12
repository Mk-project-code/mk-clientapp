import 'package:flutter/material.dart';

import 'mk_colors.dart';
import 'mk_text.dart';

/// Assembles MkColors + MkText into a Flutter ThemeData so every screen
/// picks up the MontKailash look automatically via Theme.of(context)
/// rather than each widget hardcoding colors/fonts individually.
ThemeData buildMkTheme() {
  final colorScheme = ColorScheme.fromSeed(
    seedColor: MkColors.teal,
    brightness: Brightness.light,
    primary: MkColors.teal,
    onPrimary: Colors.white,
    secondary: MkColors.deepNavy,
    surface: Colors.white,
    error: MkColors.red,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    // Sets Work Sans as the default for every TextStyle that doesn't
    // explicitly override it — MkText.* already applies it explicitly,
    // but built-in widget defaults (ElevatedButton/OutlinedButton's own
    // textStyle below, TextField's input text, etc.) don't go through
    // MkText at all and were silently falling back to the platform font
    // without this — a real, widespread bug, not a style nicety.
    fontFamily: 'WorkSans',
    scaffoldBackgroundColor: MkColors.cream,
    textTheme: TextTheme(
      headlineLarge: MkText.h1,
      headlineMedium: MkText.h2,
      headlineSmall: MkText.h3,
      bodyLarge: MkText.body,
      bodyMedium: MkText.bodySmall,
      labelSmall: MkText.caption,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: MkColors.cream,
      foregroundColor: MkColors.charcoal,
      elevation: 0,
      titleTextStyle: MkText.h3,
      surfaceTintColor: Colors.transparent,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: MkColors.teal,
        foregroundColor: Colors.white,
        disabledBackgroundColor: MkColors.lightGray,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: MkColors.teal,
        side: const BorderSide(color: MkColors.teal, width: 1.5),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: MkColors.lightGray),
      ),
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: MkColors.lightGray),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: MkColors.lightGray),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: MkColors.teal, width: 1.5),
      ),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: Colors.white,
      selectedItemColor: MkColors.teal700,
      unselectedItemColor: MkColors.mutedGray,
      type: BottomNavigationBarType.fixed,
      showUnselectedLabels: true,
    ),
    dividerTheme: const DividerThemeData(color: MkColors.hairline, thickness: 1),
  );
}
