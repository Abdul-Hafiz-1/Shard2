import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ShardColors {
  // Dynamic brand accents matching the Antigravity Charcoal & warm gold theme
  static Color accent(bool isDark) => 
      isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706); // Warm Amber Gold
      
  static Color accentPlus(bool isDark) => 
      isDark ? const Color(0xFFF59E0B) : const Color(0xFFB45309); // Accent Highlights

  // Dynamic Theme Selectors based on Antigravity/Charcoal Theme
  static Color background(bool isDark) => 
      isDark ? const Color(0xFF121214) : const Color(0xFFFFFFFF);
      
  static Color sidebarBackground(bool isDark) => 
      isDark ? const Color(0xFF0A0A0C) : const Color(0xFFF4F4F5);

  static Color text(bool isDark) => 
      isDark ? const Color(0xFFFFFFFF) : const Color(0xFF09090B);

  static Color textMuted(bool isDark) => 
      isDark ? const Color(0xFFA1A1AA) : const Color(0xFF52525B);

  static Color border(bool isDark) => 
      isDark ? const Color(0xFF27272A) : const Color(0xFFD4D4D8);

  static Color inputBackground(bool isDark) => 
      isDark ? const Color(0xFF1E1E22) : const Color(0xFFFFFFFF);

  static Color cardBackground(bool isDark) => 
      isDark ? const Color(0xFF18181B) : const Color(0xFFF4F4F5);

  static Color buttonSelected(bool isDark) => 
      isDark ? const Color(0xFF27272A) : const Color(0xFFE4E4E7);

  static Color primary = const Color(0xFFFFFFFF);
  static const Color secondary = Color(0xFF94A3B8);
  static const Color tertiary = Color(0xFF475569);
  
  static const Color error = Color(0xFFFDA4AF);
  static const Color errorContainer = Color(0xFF4C0519);
  static const Color onError = Color(0xFF881337);

  // Custom Glass overlay specs
  static Color obsidianGlass = const Color(0xFF0A0A0C).withOpacity(0.85);
  static Color frostBorder = const Color(0xFFFFFFFF).withOpacity(0.06);
  static Color userSurface = const Color(0xFFFFFFFF).withOpacity(0.05);
  static Color inputOverlay = const Color(0xFF121214).withOpacity(0.9);
}

class ShardTextStyles {
  static TextStyle displayLg(BuildContext context) => GoogleFonts.inter(
        fontSize: 40,
        fontWeight: FontWeight.bold,
        height: 1.1,
        letterSpacing: -1.5,
      );

  static TextStyle headlineLg(BuildContext context) => GoogleFonts.inter(
        fontSize: 30,
        fontWeight: FontWeight.bold,
        height: 1.2,
        letterSpacing: -0.5,
      );

  static TextStyle headlineLgMobile(BuildContext context) => GoogleFonts.inter(
        fontSize: 22,
        fontWeight: FontWeight.bold,
        height: 1.2,
      );

  static TextStyle headlineMd(BuildContext context) => GoogleFonts.inter(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 1.4,
      );

  static TextStyle bodyLg(BuildContext context) => GoogleFonts.inter(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.5,
      );

  static TextStyle bodySm(BuildContext context) => GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        height: 1.4,
        letterSpacing: 0.2,
      );

  static TextStyle labelCaps(BuildContext context) => GoogleFonts.inter(
        fontSize: 11,
        fontWeight: FontWeight.bold,
        height: 1.0,
        letterSpacing: 1.0,
      );

  static TextStyle button(BuildContext context) => GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.0,
      );
}
