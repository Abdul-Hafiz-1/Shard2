import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// A quiet, conversation-first surface system. Shard's personality lives in
/// its model tools and content, not in a competing application chrome.
class ShardColors {
  // --- OpenCode v2 Grey Ramp ---
  static const Color grey50 = Color(0xFFFFFFFF);
  static const Color grey100 = Color(0xFFFAFAFA);
  static const Color grey200 = Color(0xFFF2F2F2);
  static const Color grey300 = Color(0xFFEEEEEE);
  static const Color grey400 = Color(0xFFDBDBDB);
  static const Color grey500 = Color(0xFFAEAEAE);
  static const Color grey600 = Color(0xFF808080);
  static const Color grey700 = Color(0xFF5C5C5C);
  static const Color grey800 = Color(0xFF3A3A3A);
  static const Color grey900 = Color(0xFF2E2E2E);
  static const Color grey1000 = Color(0xFF242424);
  static const Color grey1100 = Color(0xFF161616);
  static const Color grey1200 = Color(0xFF080808);

  // --- Brand accent (reserved for selected controls and positive status) ---
  static Color accent(bool isDark) =>
      isDark ? const Color(0xFF10A37F) : const Color(0xFF0E8C6D);

  static Color accentPlus(bool isDark) =>
      isDark ? const Color(0xFF10A37F) : const Color(0xFF0E8C6D);

  // --- Dynamic Surface Layer Hierarchy ---
  // Outer Window Chassis (bg-deep)
  static Color chassis(bool isDark) =>
      isDark ? const Color(0xFF212121) : grey50;

  // Main Content Panel Surface (bg-base)
  static Color background(bool isDark) =>
      isDark ? const Color(0xFF212121) : grey50;

  // Sidebar Background (bg-deep)
  static Color sidebarBackground(bool isDark) =>
      isDark ? const Color(0xFF171717) : const Color(0xFFF9F9F9);

  // Layer 01: Raised Cards, Modals, Composer Dock
  static Color layer01(bool isDark) =>
      isDark ? const Color(0xFF2F2F2F) : grey50;

  // Layer 02: Insets, Search bars, Attachment items
  static Color layer02(bool isDark) =>
      isDark ? const Color(0xFF303030) : const Color(0xFFF4F4F4);

  // Layer 03: Hover states, Tool headers, Active items
  static Color layer03(bool isDark) =>
      isDark ? const Color(0xFF3A3A3A) : const Color(0xFFEDEDED);

  // Layer 04: Prominent pill boundaries
  static Color layer04(bool isDark) =>
      isDark ? const Color(0xFF4A4A4A) : const Color(0xFFE0E0E0);

  // Compatibility aliases
  static Color cardBackground(bool isDark) => layer01(isDark);
  static Color inputBackground(bool isDark) => layer01(isDark);
  static Color buttonSelected(bool isDark) => layer03(isDark);

  // --- Text Hierarchy ---
  static Color text(bool isDark) =>
      isDark ? const Color(0xFFF5F5F5) : const Color(0xFF1F1F1F);

  static Color textMuted(bool isDark) =>
      isDark ? const Color(0xFFB4B4B4) : const Color(0xFF6E6E6E);

  static Color textSubtle(bool isDark) =>
      isDark ? const Color(0xFF8E8E8E) : const Color(0xFF8E8E8E);

  // --- Hairline Borders ---
  static Color borderMuted(bool isDark) =>
      isDark ? const Color(0x0DFFFFFF) : const Color(0x0A000000); // 5%

  static Color borderSubtle(bool isDark) =>
      isDark ? const Color(0x14FFFFFF) : const Color(0x10000000); // 8%

  static Color border(bool isDark) =>
      isDark ? const Color(0x14FFFFFF) : const Color(0x14000000); // 8%

  static Color borderBase(bool isDark) => border(isDark);

  static Color borderStrong(bool isDark) =>
      isDark ? const Color(0x29FFFFFF) : const Color(0x20000000); // 16%

  // --- Primary / Utility ---
  static Color primary = const Color(0xFFFFFFFF);
  static const Color secondary = Color(0xFF94A3B8);
  static const Color tertiary = Color(0xFF475569);

  static const Color error = Color(0xFFFDA4AF);
  static const Color errorContainer = Color(0xFF4C0519);
  static const Color onError = Color(0xFF881337);

  // Custom Glass overlay specs
  static Color obsidianGlass = const Color(0xFF080808).withOpacity(0.92);
  static Color frostBorder = const Color(0xFFFFFFFF).withOpacity(0.08);
  static Color userSurface = const Color(0xFF242424);
  static Color inputOverlay = const Color(0xFF080808).withOpacity(0.92);

  // Focus Ring
  static const Color focusRing = Color(0xFF10A37F);
}

/// Geometry tuned for focused reading and a generous prompt composer.
class ShardDimensions {
  // Shell insets
  static const double shellInset = 8.0;
  static const double titlebarHeight = 36.0;
  static const double sidebarWidth = 260.0;
  static const double maxSessionWidth = 768.0;

  // Radii
  static const double r4 = 4.0;
  static const double r6 = 6.0;
  static const double r8 = 8.0;
  static const double r10 = 12.0;
  static const double r12 = 12.0;
  static const double r16 = 16.0;

  // Component heights
  static const double buttonHeightSm = 26.0;
  static const double buttonHeightMd = 32.0;
  static const double buttonHeightLg = 38.0;
  static const double sessionRowHeight = 36.0;
}

/// Elevated and hairline shadow decorations matching OpenCode
class ShardShadows {
  static List<BoxShadow> raised(bool isDark) {
    if (!isDark) {
      return [
        BoxShadow(
          color: Colors.black.withOpacity(0.04),
          blurRadius: 4,
          offset: const Offset(0, 1),
        ),
      ];
    }
    return [
      BoxShadow(
        color: Colors.black.withOpacity(0.50),
        blurRadius: 6,
        offset: const Offset(0, 2),
      ),
    ];
  }

  static List<BoxShadow> floating(bool isDark) {
    if (!isDark) {
      return [
        BoxShadow(
          color: Colors.black.withOpacity(0.08),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ];
    }
    return [
      BoxShadow(
        color: Colors.black.withOpacity(0.65),
        blurRadius: 20,
        offset: const Offset(0, 6),
      ),
    ];
  }
}

/// Typography tokens calibrated to OpenCode Desktop specifications
class ShardTextStyles {
  // Display
  static TextStyle displayLg(BuildContext context) => GoogleFonts.inter(
        fontSize: 34,
        fontWeight: FontWeight.w700,
        height: 1.15,
        letterSpacing: -1.0,
      );

  // Headlines
  static TextStyle headlineLg(BuildContext context) => GoogleFonts.inter(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        height: 1.25,
        letterSpacing: -0.4,
      );

  static TextStyle headlineLgMobile(BuildContext context) => GoogleFonts.inter(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        height: 1.25,
        letterSpacing: -0.3,
      );

  static TextStyle headlineMd(BuildContext context) => GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.4,
      );

  // Body text: OpenCode uses 13px / 14px with 440 weight
  static TextStyle bodyLg(BuildContext context) => GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.5,
      );

  static TextStyle bodySm(BuildContext context) => GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        height: 1.45,
      );

  // Section headers & utility tags: OpenCode uses 11px uppercase with 0.05em tracking
  static TextStyle labelCaps(BuildContext context) => GoogleFonts.inter(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        height: 1.0,
        letterSpacing: 0.6,
      );

  static TextStyle button(BuildContext context) => GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        height: 1.0,
      );

  // Monospace for code, parameters, latency badges, token metrics
  static TextStyle mono(BuildContext context, {double fontSize = 12, FontWeight fontWeight = FontWeight.w400}) =>
      GoogleFonts.ibmPlexMono(
        fontSize: fontSize,
        fontWeight: fontWeight,
        height: 1.4,
      );
}
