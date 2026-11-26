import 'package:flutter/material.dart';

/// Design tokens specifically tailored for senior-friendly readability,
/// high contrast (WCAG AAA / AA), and large touch targets (minimum 48dp, primary 56dp).
class AppTheme {
  AppTheme._();

  // Typography tokens (Grotesque / Atkinson Hyperlegible)
  static const String fontFamily = 'AtkinsonHyperlegible';

  // Warm Organic Minimalist Palette (Rebrand)
  static const Color surfaceCanvas = Color(0xFFF5EFEB); // Natural warm linen/bisque canvas
  static const Color surfaceBackground = surfaceCanvas; // Compatibility alias
  static const Color surfaceCard = Color(0xFFFFFFFF); // Warm pure white
  static const Color surfaceCardTinted = Color(0xFFEFE7DC); // Soft biscuit tint for secondary pills
  static const Color surfaceDock = Color(0xFF1C1B1A); // Deep charcoal dock
  static const Color carbonBlack = Color(0xFF1C1B1A); // High contrast charcoal text/elements

  static const Color textPrimary = Color(0xFF1C1B1A); // High contrast text (13:1 on canvas)
  static const Color textSecondary = Color(0xFF5E5A54); // Warm sepia / neutral secondary
  static const Color textMuted = Color(0xFF8F8A82); // Muted metadata
  static const Color borderHairline = Color(0xFFE8E2D8); // 1px warm structural hairline
  static const Color borderSubtle = Color(0xFFE8E2D8);

  // Brand Accents
  static const Color accentCoral = Color(0xFFFF7547); // Warm Terracotta Solar (signature primary)
  static const Color accentCoralSoft = Color(0xFFFFECE5); // Soft coral pill background
  static const Color accentAmber = Color(0xFFE5933A); // Warm amber for intermediate urgency
  static const Color swissRed = Color(0xFFE04838); // Warm tomato red (compatibility & discard)

  // Backward compatibility alias for scanner laser
  static const Color primaryGreen = Color(0xFF2E7D32);
  static const Color primaryGreenLight = Color(0xFFE8F5E9);

  // Status Colors (Warm harmonious semantic indicators)
  static const Color statusOk = Color(0xFF2E7D32);
  static const Color statusOkBg = Color(0xFFEAF5EC);

  static const Color statusAttention = Color(0xFFD97706);
  static const Color statusAttentionBg = Color(0xFFFFF3E6);

  static const Color statusUrgent = Color(0xFFEA580C);
  static const Color statusUrgentBg = Color(0xFFFFEFE6);

  static const Color statusExpired = Color(0xFFDC2626);
  static const Color statusExpiredBg = Color(0xFFFDE8E8);

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: surfaceCanvas,
      colorScheme: const ColorScheme.light(
        primary: carbonBlack,
        onPrimary: Colors.white,
        secondary: accentCoral,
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
          backgroundColor: carbonBlack,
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
          backgroundColor: carbonBlack,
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
      dividerTheme: const DividerThemeData(
        color: borderHairline,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
