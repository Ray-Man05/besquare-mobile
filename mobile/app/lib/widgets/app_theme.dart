/// Thème de l'application : couleurs navy/gold du cahier des charges.
import 'package:flutter/material.dart';

// --- Couleurs Mode Clair ---
const Color kNavy = Color(0xFF002952);
const Color kGold = Color(0xFFB89D5C);
const Color kBackground = Color(0xFFF3F6FA);
const Color kSurface = Colors.white;
const Color kInk = Color(0xFF1C2733);
const Color kInkSoft = Color(0xFF556270);
const Color kLine = Color(0xFFD8E1EC);

// --- Alternatives Mode Sombre ---
const Color kNavyDark = Color(0xFF60A5FA); // Cyan / bleu clair très lisible sur fond sombre
const Color kGoldDark = Color(0xFFFBBF24); // Or / ambre éclatant
const Color kBackgroundDark = Color(0xFF0F172A); // Slate 900
const Color kSurfaceDark = Color(0xFF1E293B); // Slate 800
const Color kInkDark = Color(0xFFF8FAFC); // Blanc / Slate 50
const Color kInkSoftDark = Color(0xFF94A3B8); // Slate 400
const Color kLineDark = Color(0xFF334155); // Slate 700

// --- Helpers Dynamiques ---
bool isDarkMode(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

Color cNavy(BuildContext context) => isDarkMode(context) ? kNavyDark : kNavy;
Color cGold(BuildContext context) => isDarkMode(context) ? kGoldDark : kGold;
Color cBackground(BuildContext context) => isDarkMode(context) ? kBackgroundDark : kBackground;
Color cSurface(BuildContext context) => isDarkMode(context) ? kSurfaceDark : kSurface;
Color cInk(BuildContext context) => isDarkMode(context) ? kInkDark : kInk;
Color cInkSoft(BuildContext context) => isDarkMode(context) ? kInkSoftDark : kInkSoft;
Color cLine(BuildContext context) => isDarkMode(context) ? kLineDark : kLine;

Color getInk(BuildContext context) => cInk(context);
Color getInkSoft(BuildContext context) => cInkSoft(context);

/// Thème clair de l'application Smart Absence.
ThemeData get appTheme {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: kBackground,
    primaryColor: kNavy,
    colorScheme: const ColorScheme.light(
      primary: kNavy,
      secondary: kGold,
      surface: kSurface,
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
      fillColor: kSurface,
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
      color: kSurface,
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
