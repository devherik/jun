// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// Design system tokens for "Jun: The River of Thoughts"
/// Rooted in nature: Morning Mist, Forest Pine, Slate Bark, and River Stone.
class JunTheme {
  // Brand & Landscape Colors (The River Palette)
  static const Color primary = Color(0xFF284B3D); // Forest Pine
  static const Color primaryLight = Color(0xFFEBF2EE); // Pine Dew
  static const Color textDark = Color(0xFF1C211E); // Slate Bark
  static const Color textMedium = Color(0xFF5F6B64); // Moss Zinc
  static const Color textLight = Color(0xFF98A29B); // River Pebble
  static const Color riverStone = Color(0xFF262A28); // Charcoal Pebble Action

  // Backgrounds & Boundaries
  static const Color bgCanvas = Color(0xFFF7F8F6); // Morning Mist
  static const Color bgCard = Colors.white; // Polished Porcelain / River Stone
  static const Color border = Color(0xFFE5E9E6); // River Mist Hairline

  // Ambient Natural Shadows (Soft diffusion without harsh drop shadows)
  static List<BoxShadow> get softShadow => [
    const BoxShadow(
      color: Color(0x0A1C211E), // 4% Slate Bark diffusion
      blurRadius: 16,
      offset: Offset(0, 4),
    ),
  ];

  /// Generates the MaterialApp theme using Inter with generous, unhurried line-heights.
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        primary: primary,
        surface: bgCard,
      ),
      scaffoldBackgroundColor: bgCanvas,
      textTheme: GoogleFonts.interTextTheme().copyWith(
        titleLarge: GoogleFonts.inter(
          color: textDark,
          fontWeight: FontWeight.w600,
          fontSize: 20,
          letterSpacing: -0.02,
        ),
        titleMedium: GoogleFonts.inter(
          color: textDark,
          fontWeight: FontWeight.w600,
          fontSize: 16,
          letterSpacing: -0.01,
        ),
        bodyLarge: GoogleFonts.inter(
          color: textDark,
          fontSize: 14.5,
          height: 1.6,
        ),
        bodyMedium: GoogleFonts.inter(
          color: textMedium,
          fontSize: 13,
          height: 1.5,
        ),
        labelSmall: GoogleFonts.inter(
          color: textLight,
          fontSize: 11,
          letterSpacing: 0.02,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: border,
        space: 1,
        thickness: 1,
      ),
    );
  }
}
