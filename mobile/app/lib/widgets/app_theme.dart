library;

/// Design system BeSquare : palette navy / crème, Urbanist + Geist Mono.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_icons.dart';

const String kFontFamily = 'Urbanist';

/// Police secondaire : données et métadonnées (heures, dates, matricules, codes, tags).
const String kMonoFont = 'GeistMono';

// --- Palette de marque ---
const Color kPrimary = Color(0xFF2F466F); // --primary
const Color kAccent = Color(
  0xFFE4E3BC,
); // --accent (crème) — sur fond navy, indicateur de navigation
const Color kPrimaryDark = Color(
  0xFF8FA8D6,
); // primary éclairci, lisible sur fond sombre
const Color kPrimaryButtonDark = Color(
  0xFF3D5A8C,
); // fond des boutons en mode sombre

// --- Statuts pastel : fond pastel + texte dans un ton profond de la même teinte (contraste ≥ 4.5) ---
const Color kSuccess = Color(0xFF2D6A45);
const Color kSuccessSoft = Color(0xFFDCEFE2);
const Color kDanger = Color(0xFFA23B32);
const Color kDangerSoft = Color(0xFFF8DDDA);
const Color kWarning = Color(0xFF7A5810);
const Color kWarningSoft = Color(0xFFF6E7BE);
const Color kSuccessDark = Color(0xFF9FD3B0);
const Color kSuccessSoftDark = Color(0xFF1F3A2A);
const Color kDangerDark = Color(0xFFF0A9A2);
const Color kDangerSoftDark = Color(0xFF42221F);
const Color kWarningDark = Color(0xFFE9CF8A);
const Color kWarningSoftDark = Color(0xFF3D321A);

// --- Neutres mode clair ---
const Color kBackground = Color(0xFFF7F5F1); // --background
const Color kSurface = Color(0xFFFFFFFF);
const Color kSurfaceMuted = Color(
  0xFFE8EBED,
); // --secondary (champs, pistes, pastilles neutres)
const Color kInk = Color(0xFF050315); // --text
const Color kInkSoft = Color(0xFF5F5D70);
const Color kLine = Color(0xFFE8EBED); // --secondary

// --- Neutres mode sombre (dérivés de la palette) ---
const Color kBackgroundDark = Color(0xFF0B0F17);
const Color kSurfaceDark = Color(0xFF141A26);
const Color kSurfaceMutedDark = Color(0xFF1E2636);
const Color kInkDark = Color(0xFFF7F5F1);
const Color kInkSoftDark = Color(0xFFA3A9B8);
const Color kLineDark = Color(0xFF263044);

// --- Helpers dynamiques (clair / sombre) ---
bool isDarkMode(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

Color _pick(BuildContext c, Color light, Color dark) =>
    isDarkMode(c) ? dark : light;

Color cPrimary(BuildContext c) => _pick(c, kPrimary, kPrimaryDark);
Color cBackground(BuildContext c) => _pick(c, kBackground, kBackgroundDark);
Color cSurface(BuildContext c) => _pick(c, kSurface, kSurfaceDark);
Color cSurfaceMuted(BuildContext c) =>
    _pick(c, kSurfaceMuted, kSurfaceMutedDark);
Color cInk(BuildContext c) => _pick(c, kInk, kInkDark);
Color cInkSoft(BuildContext c) => _pick(c, kInkSoft, kInkSoftDark);
Color cLine(BuildContext c) => _pick(c, kLine, kLineDark);
Color cSuccess(BuildContext c) => _pick(c, kSuccess, kSuccessDark);
Color cDanger(BuildContext c) => _pick(c, kDanger, kDangerDark);
Color cWarning(BuildContext c) => _pick(c, kWarning, kWarningDark);
Color cSuccessSoft(BuildContext c) => _pick(c, kSuccessSoft, kSuccessSoftDark);
Color cDangerSoft(BuildContext c) => _pick(c, kDangerSoft, kDangerSoftDark);
Color cWarningSoft(BuildContext c) => _pick(c, kWarningSoft, kWarningSoftDark);


/// [color] = teinte du statut (icône, trait), [bg] = pastel (pistes), [icon] = pictogramme Phosphor.
typedef StatusStyle = ({Color color, Color bg, IconData icon, String label});

/// Couleurs et libellé d'un statut de présence.
StatusStyle presenceStyle(BuildContext context, String statut) {
  switch (statut) {
    case 'present':
      return (
        color: cSuccess(context),
        bg: cSuccessSoft(context),
        icon: AppIcons.checkCircle,
        label: 'Présent',
      );
    case 'absent':
      return (
        color: cDanger(context),
        bg: cDangerSoft(context),
        icon: AppIcons.xCircle,
        label: 'Absent',
      );
    case 'retard':
      return (
        color: cWarning(context),
        bg: cWarningSoft(context),
        icon: AppIcons.clock,
        label: 'Retard',
      );
    case 'excuse':
      return (
        color: cInkSoft(context),
        bg: cSurfaceMuted(context),
        icon: AppIcons.minusCircle,
        label: 'Excusé',
      );
    default:
      return (
        color: cInkSoft(context),
        bg: cSurfaceMuted(context),
        icon: AppIcons.minusCircle,
        label: statut,
      );
  }
}

/// Couleurs et libellé d'un statut de réclamation.
StatusStyle reclamationStyle(BuildContext context, String statut) {
  switch (statut) {
    case 'accepted':
      return (
        color: cSuccess(context),
        bg: cSuccessSoft(context),
        icon: AppIcons.checkCircle,
        label: 'Acceptée',
      );
    case 'rejected':
      return (
        color: cDanger(context),
        bg: cDangerSoft(context),
        icon: AppIcons.xCircle,
        label: 'Rejetée',
      );
    default:
      return (
        color: cWarning(context),
        bg: cWarningSoft(context),
        icon: AppIcons.hourglassMedium,
        label: 'En attente',
      );
  }
}

/// Thème Material 3 complet pour le mode clair ou sombre.
ThemeData buildAppTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final primary = dark ? kPrimaryDark : kPrimary;
  final buttonBg = dark ? kPrimaryButtonDark : kPrimary;
  final bg = dark ? kBackgroundDark : kBackground;
  final surface = dark ? kSurfaceDark : kSurface;
  final muted = dark ? kSurfaceMutedDark : kSurfaceMuted;
  final ink = dark ? kInkDark : kInk;
  final soft = dark ? kInkSoftDark : kInkSoft;
  final line = dark ? kLineDark : kLine;
  final danger = dark ? kDangerDark : kDanger;

  final radius14 = BorderRadius.circular(14);
  OutlineInputBorder inputBorder(Color c, [double w = 1]) => OutlineInputBorder(
    borderRadius: radius14,
    borderSide: BorderSide(color: c, width: w),
  );

  final scheme =
      ColorScheme.fromSeed(
        seedColor: kPrimary,
        brightness: brightness,
      ).copyWith(
        primary: primary,
        onPrimary: Colors.white,
        secondary: muted,
        onSecondary: ink,
        surface: surface,
        onSurface: ink,
        onSurfaceVariant: soft,
        outline: line,
        outlineVariant: line,
        error: danger,
        surfaceContainerLowest: surface,
        surfaceContainerLow: surface,
        surfaceContainer: surface,
        surfaceContainerHigh: surface,
        surfaceContainerHighest: muted,
      );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: kFontFamily,
    colorScheme: scheme,
    scaffoldBackgroundColor: bg,
    canvasColor: bg,
    dividerColor: line,
    textTheme: TextTheme(
      displaySmall: TextStyle(
        fontSize: 34,
        fontWeight: FontWeight.w100,
        letterSpacing: -0.6,
        height: 1.1,
        color: ink,
      ),
      headlineMedium: TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.w300,
        letterSpacing: -0.4,
        color: ink,
      ),
      headlineSmall: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w300,
        letterSpacing: -0.3,
        color: ink,
      ),
      titleLarge: TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w300,
        letterSpacing: -0.2,
        color: ink,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w300,
        color: ink,
      ),
      titleSmall: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: ink,
      ),
      bodyLarge: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w300,
        color: ink,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w300,
        color: ink,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: soft,
      ),
      labelLarge: const TextStyle(fontSize: 15, fontWeight: FontWeight.w400),
      labelMedium: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        color: soft,
      ),
      labelSmall: TextStyle(
        fontFamily: kMonoFont,
        fontSize: 11,
        fontWeight: FontWeight.w400,
        color: soft,
      ),
    ),
    actionIconTheme: ActionIconThemeData(
      backButtonIconBuilder: (_) => const Icon(AppIcons.arrowLeft),
      closeButtonIconBuilder: (_) => const Icon(AppIcons.x),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      foregroundColor: ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleSpacing: 20,
      systemOverlayStyle: dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      titleTextStyle: TextStyle(
        fontFamily: kFontFamily,
        fontSize: 22,
        fontWeight: FontWeight.w300,
        letterSpacing: -0.3,
        color: ink,
      ),
    ),
    cardTheme: CardThemeData(
      color: surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: line),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: buttonBg,
        foregroundColor: Colors.white,
        disabledBackgroundColor: muted,
        elevation: 0,
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: radius14),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 22),
        textStyle: const TextStyle(
          fontFamily: kFontFamily,
          fontSize: 15,
          fontWeight: FontWeight.w400,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: buttonBg,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: radius14),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 22),
        textStyle: const TextStyle(
          fontFamily: kFontFamily,
          fontSize: 15,
          fontWeight: FontWeight.w400,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ink,
        backgroundColor: surface,
        side: BorderSide(color: line, width: 1.2),
        shape: RoundedRectangleBorder(borderRadius: radius14),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 22),
        textStyle: const TextStyle(
          fontFamily: kFontFamily,
          fontSize: 15,
          fontWeight: FontWeight.w400,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: primary,
        shape: RoundedRectangleBorder(borderRadius: radius14),
        textStyle: const TextStyle(
          fontFamily: kFontFamily,
          fontSize: 14,
          fontWeight: FontWeight.w400,
        ),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: ink),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: muted,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: inputBorder(Colors.transparent),
      enabledBorder: inputBorder(Colors.transparent),
      focusedBorder: inputBorder(primary, 1.6),
      errorBorder: inputBorder(danger),
      focusedErrorBorder: inputBorder(danger, 1.6),
      labelStyle: TextStyle(color: soft, fontWeight: FontWeight.w400),
      floatingLabelStyle: TextStyle(
        color: primary,
        fontWeight: FontWeight.w400,
      ),
      hintStyle: TextStyle(color: soft, fontWeight: FontWeight.w300),
      prefixIconColor: soft,
      suffixIconColor: soft,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: surface,
      selectedColor: primary,
      side: BorderSide(color: line),
      shape: const StadiumBorder(),
      showCheckmark: false,
      labelStyle: TextStyle(
        fontFamily: kFontFamily,
        fontSize: 13,
        fontWeight: FontWeight.w400,
        color: ink,
      ),
      secondaryLabelStyle: const TextStyle(
        fontFamily: kFontFamily,
        fontSize: 13,
        fontWeight: FontWeight.w400,
        color: Colors.white,
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Colors.white : soft,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? buttonBg : muted,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Colors.transparent : line,
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      side: BorderSide(color: soft, width: 1.5),
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? buttonBg : Colors.transparent,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 72,
      indicatorColor: dark ? primary.withValues(alpha: 0.16) : kAccent,
      indicatorShape: RoundedRectangleBorder(borderRadius: radius14),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontFamily: kFontFamily,
          fontSize: 12,
          fontWeight: s.contains(WidgetState.selected)
              ? FontWeight.w500
              : FontWeight.w400,
          color: s.contains(WidgetState.selected) ? primary : soft,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          size: 24,
          color: s.contains(WidgetState.selected) ? primary : soft,
        ),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titleTextStyle: TextStyle(
        fontFamily: kFontFamily,
        fontSize: 20,
        fontWeight: FontWeight.w300,
        letterSpacing: -0.2,
        color: ink,
      ),
      contentTextStyle: TextStyle(
        fontFamily: kFontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w300,
        height: 1.45,
        color: soft,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: line,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? kSurfaceMutedDark : kInk,
      shape: RoundedRectangleBorder(borderRadius: radius14),
      contentTextStyle: const TextStyle(
        fontFamily: kFontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: Colors.white,
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: surface,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: radius14,
        side: BorderSide(color: line),
      ),
      textStyle: TextStyle(
        fontFamily: kFontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: ink,
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: soft,
      titleTextStyle: TextStyle(
        fontFamily: kFontFamily,
        fontSize: 15,
        fontWeight: FontWeight.w300,
        color: ink,
      ),
      subtitleTextStyle: TextStyle(
        fontFamily: kFontFamily,
        fontSize: 13,
        fontWeight: FontWeight.w400,
        color: soft,
      ),
    ),
    dividerTheme: DividerThemeData(color: line, thickness: 1, space: 1),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: primary,
      linearTrackColor: muted,
    ),
    badgeTheme: BadgeThemeData(
      backgroundColor: danger,
      textStyle: const TextStyle(
        fontFamily: kFontFamily,
        fontSize: 10,
        fontWeight: FontWeight.w500,
      ),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: dark ? kSurfaceMutedDark : kInk,
        borderRadius: BorderRadius.circular(10),
      ),
      textStyle: const TextStyle(
        fontFamily: kFontFamily,
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: Colors.white,
      ),
    ),
  );
}
