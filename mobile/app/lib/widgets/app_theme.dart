/// Thème de l'application : couleurs navy/gold du cahier des charges.
import 'package:flutter/material.dart';

/// Couleur principale : navy #002952
const Color kNavy = Color(0xFF002952);
/// Couleur d'accent : gold #B89D5C
const Color kGold = Color(0xFFB89D5C);
/// Fond de l'application
const Color kBackground = Color(0xFFF3F6FA);
/// Texte principal
const Color kInk = Color(0xFF1C2733);
/// Texte secondaire
const Color kInkSoft = Color(0xFF556270);
/// Bordures
const Color kLine = Color(0xFFD8E1EC);

/// Texte principal dynamique selon le mode (clair/sombre)
Color getInk(BuildContext context) => Theme.of(context).brightness == Brightness.dark ? Colors.white : kInk;

/// Texte secondaire dynamique selon le mode (clair/sombre)
Color getInkSoft(BuildContext context) => Theme.of(context).brightness == Brightness.dark ? const Color(0xFF94A3B8) : kInkSoft;

/// Thème de l'application Smart Absence.
ThemeData get appTheme {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: kBackground,
    primaryColor: kNavy,
    colorScheme: const ColorScheme.light(
      primary: kNavy,
      secondary: kGold,
      surface: Colors.white,
      background: kBackground,
      onPrimary: Colors.white,
      onSecondary: Color(0xFF332000),
      onSurface: kInk,
      onBackground: kInk,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: kNavy,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: true,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: kNavy,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: kNavy,
        side: const BorderSide(color: kNavy),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: kLine),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: kLine),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: kGold, width: 2),
      ),
      labelStyle: const TextStyle(color: kInkSoft),
    ),
    cardTheme: const CardThemeData(
      color: Colors.white,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(8)),
        side: BorderSide(color: kLine),
      ),
    ),
    textTheme: const TextTheme(
      headlineLarge: TextStyle(
        fontFamily: 'Georgia',
        fontSize: 22,
        fontWeight: FontWeight.bold,
        color: kNavy,
      ),
      headlineMedium: TextStyle(
        fontFamily: 'Georgia',
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: kNavy,
      ),
      titleLarge: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: kInk,
      ),
      bodyLarge: TextStyle(
        fontSize: 14,
        color: kInk,
      ),
      bodyMedium: TextStyle(
        fontSize: 13,
        color: kInkSoft,
      ),
    ),
  );
}
