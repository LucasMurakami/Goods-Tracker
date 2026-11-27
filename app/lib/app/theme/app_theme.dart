import 'package:flutter/material.dart';

/// Design tokens specifically tailored for senior-friendly readability,
/// high contrast (WCAG AAA / AA), and large touch targets (minimum 48dp, primary 56dp).
class AppTheme {
  AppTheme._();

  // Typography tokens (Grotesque / Atkinson Hyperlegible)
  static const String fontFamily = 'AtkinsonHyperlegible';

  // Clean marketplace palette (iFood-inspired): white canvas, one appetizing
  // brand red, soft grey fills instead of outlined boxes.
  static const Color surfaceCanvas = Color(0xFFFFFFFF); // Clean white canvas
  static const Color surfaceBackground = surfaceCanvas; // Compatibility alias
  static const Color surfaceCard = Color(0xFFFFFFFF);
  static const Color surfaceCardTinted = Color(0xFFF4F4F5); // Grey fill for search, chips, tiles
  static const Color surfaceSunken = Color(0xFFF7F7F7); // Section backgrounds / expanded areas
  static const Color surfaceDock = Color(0xFFFFFFFF); // Bottom navigation bar
  static const Color carbonBlack = Color(0xFF1C1B1A); // High contrast text/elements

  static const Color textPrimary = Color(0xFF1C1B1A); // 17:1 on white
  static const Color textSecondary = Color(0xFF575757); // 7:1 on white
  static const Color textMuted = Color(0xFF6E6E6E); // 5.1:1 on white (still AA for body text)
  static const Color borderHairline = Color(0xFFEAEAEA);
  static const Color borderSubtle = Color(0xFFEAEAEA);

  // Brand Accents
  static const Color brandRed = Color(0xFFD9261C); // Signature red (4.9:1 with white text)
  static const Color brandRedSoft = Color(0xFFFDECEA); // Selected tiles / soft highlights
  static const Color accentCoral = brandRed; // Compatibility alias (scanner, CTAs)
  static const Color accentCoralSoft = brandRedSoft; // Compatibility alias
  static const Color accentAmber = Color(0xFFE5933A); // Warm amber for intermediate urgency
  static const Color swissRed = Color(0xFFD9261C); // Destructive actions

  // Backward compatibility alias for scanner laser
  static const Color primaryGreen = Color(0xFF2E7D32);
  static const Color primaryGreenLight = Color(0xFFE8F5E9);

  // Status Colors (Warm harmonious semantic indicators)
  static const Color statusOk = Color(0xFF2E7D32);
  static const Color statusOkBg = Color(0xFFEAF5EC);

  static const Color statusAttention = Color(0xFF9A5800);
  static const Color statusAttentionBg = Color(0xFFFFF3E6);

  static const Color statusUrgent = Color(0xFFC03A08);
  static const Color statusUrgentBg = Color(0xFFFFEFE6);

  static const Color statusExpired = Color(0xFFB91C1C);
  static const Color statusExpiredBg = Color(0xFFFDE8E8);

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: surfaceCanvas,
      colorScheme: const ColorScheme.light(
        primary: brandRed,
        onPrimary: Colors.white,
        secondary: carbonBlack,
        onSecondary: Colors.white,
        surface: surfaceCard,
        onSurface: textPrimary,
        outline: borderHairline,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: surfaceCanvas,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 24,
          fontWeight: FontWeight.w800,
          color: textPrimary,
          letterSpacing: -0.5,
        ),
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          fontFamily: fontFamily,
          fontSize: 26,
          fontWeight: FontWeight.w800,
          color: textPrimary,
          letterSpacing: -0.5,
          height: 1.2,
        ),
        titleLarge: TextStyle(
          fontFamily: fontFamily,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: textPrimary,
          letterSpacing: -0.3,
          height: 1.25,
        ),
        titleMedium: TextStyle(
          fontFamily: fontFamily,
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: textPrimary,
          letterSpacing: -0.2,
          height: 1.3,
        ),
        bodyLarge: TextStyle(
          fontFamily: fontFamily,
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: textPrimary,
          height: 1.4,
        ),
        bodyMedium: TextStyle(
          fontFamily: fontFamily,
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: textSecondary,
          height: 1.4,
        ),
        labelLarge: TextStyle(
          fontFamily: fontFamily,
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: textPrimary,
          letterSpacing: 0.1,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: brandRed,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          elevation: 0,
          backgroundColor: brandRed,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          elevation: 0,
          foregroundColor: carbonBlack,
          minimumSize: const Size(double.infinity, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          side: const BorderSide(color: borderHairline, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        backgroundColor: surfaceCanvas,
        elevation: 0,
        indicatorColor: surfaceCardTinted,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: fontFamily,
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
            color: isSelected ? carbonBlack : textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 24,
            color: isSelected ? carbonBlack : textSecondary,
          );
        }),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: borderHairline, width: 1.0),
        ),
        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceCardTinted,
        hintStyle: const TextStyle(fontFamily: fontFamily, color: textMuted, fontSize: 16),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: carbonBlack, width: 1.5),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: surfaceCard,
        surfaceTintColor: Colors.transparent,
        showDragHandle: false,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surfaceCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: carbonBlack,
        actionTextColor: const Color(0xFFFF8A80),
        contentTextStyle: const TextStyle(
          fontFamily: fontFamily,
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dividerTheme: const DividerThemeData(
        color: borderHairline,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
