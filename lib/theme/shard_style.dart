import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ShardColors {
  static const Color background = Color(0xFF07080B); // Obsidian Black
  static const Color surface = Color(0xFF0F1015); // Cool Slate Charcoal
  static const Color surfaceDim = Color(0xFF0D0D12);
  static const Color surfaceContainer = Color(0xFF16171E);
  static const Color surfaceContainerLow = Color(0xFF121319);
  static const Color surfaceContainerHigh = Color(0xFF1F202B);
  static const Color surfaceContainerHighest = Color(0xFF2B2C3B);
  
  static const Color primary = Color(0xFFF8FAFC); // Pure Titanium White
  static const Color secondary = Color(0xFF94A3B8); // Silver Cool Slate
  static const Color tertiary = Color(0xFF475569); // Muted Steel
  
  static const Color primaryContainer = Color(0xFF1E293B);
  static const Color onPrimary = Color(0xFF090A0F); // High-contrast Pitch Black
  static const Color onPrimaryContainer = Color(0xFFF1F5F9);
  static const Color onSecondary = Color(0xFF090A0F);
  
  static const Color accent = Color(0xFF4FE0B6); // Sleek Cybernetic Mint/Cyan Accent
  
  static const Color error = Color(0xFFFDA4AF); // Rose Muted Red
  static const Color errorContainer = Color(0xFF4C0519);
  static const Color onError = Color(0xFF881337);
  
  static const Color mutedSlate = Color(0xFF64748B);
  static const Color onSurface = Color(0xFFF1F5F9); // Light Grayish White
  static const Color onSurfaceVariant = Color(0xFF94A3B8); // Cool Slate
  static const Color outline = Color(0xFF334155); // Slate gray outline
  static const Color outlineVariant = Color(0xFF1E293B);
  
  // Custom Glass Specs
  static Color obsidianGlass = const Color(0xFF090A0F).withOpacity(0.7);
  static Color frostBorder = const Color(0xFFFFFFFF).withOpacity(0.06);
  static Color userSurface = const Color(0xFFFFFFFF).withOpacity(0.08);
  static Color inputOverlay = const Color(0xFF090A0F).withOpacity(0.9);
}

class ShardTextStyles {
  static TextStyle displayLg(BuildContext context) => GoogleFonts.spaceGrotesk(
        fontSize: 48,
        fontWeight: FontWeight.bold,
        height: 1.1,
        letterSpacing: -2.0,
        color: ShardColors.onSurface,
      );

  static TextStyle headlineLg(BuildContext context) => GoogleFonts.spaceGrotesk(
        fontSize: 32,
        fontWeight: FontWeight.bold,
        height: 1.2,
        letterSpacing: -0.6,
        color: ShardColors.onSurface,
      );

  static TextStyle headlineLgMobile(BuildContext context) => GoogleFonts.spaceGrotesk(
        fontSize: 24,
        fontWeight: FontWeight.bold,
        height: 1.2,
        color: ShardColors.onSurface,
      );

  static TextStyle headlineMd(BuildContext context) => GoogleFonts.spaceGrotesk(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.4,
        color: ShardColors.onSurface,
      );

  static TextStyle bodyLg(BuildContext context) => GoogleFonts.outfit(
        fontSize: 16,
        fontWeight: FontWeight.w300,
        height: 1.5,
        color: ShardColors.onSurface,
      );

  static TextStyle bodySm(BuildContext context) => GoogleFonts.outfit(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        height: 1.4,
        letterSpacing: 0.6,
        color: ShardColors.onSurfaceVariant,
      );

  static TextStyle labelCaps(BuildContext context) => GoogleFonts.outfit(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 1.0,
        letterSpacing: 1.2,
        color: ShardColors.mutedSlate,
      );

  static TextStyle button(BuildContext context) => GoogleFonts.spaceGrotesk(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        height: 1.0,
        color: ShardColors.onSurface,
      );
}
