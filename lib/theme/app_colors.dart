
import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Brand: restrained champagne gold
  static const Color primary = Color(0xFFC6A66B);
  static const Color accent = Color(0xFFB8A06A);

  // Keep existing glow constants for compatibility with current screens.
  static const Color glowBlue = Color(0xFF4C8DFF);
  static const Color glowPurple = Color(0xFF8B5CF6);
  static const Color glowTeal = Color(0xFF2DD4BF);

  // Backgrounds
  static const Color scaffold = Color(0xFF0B0D0F);
  static const Color scaffoldDeep = Color(0xFF070809);

  static const List<Color> authGradient = [
    Color(0xFF070809),
    Color(0xFF0B0D0F),
    Color(0xFF121518),
  ];

  static const List<Color> headerGradient = [
    Color(0xFF151719),
    Color(0xFF202326),
  ];

  // Surfaces
  static const Color card = Color(0xFF191C20);
  static const Color glass = Color(0xFF14171A);
  static const Color glassBorder = Color(0xFF34383D);

  // Text
  static const Color white = Color(0xFFF7F5F0);
  static const Color textPrimary = Color(0xFFF1E9DA);
  static const Color textSecondary = Color(0xFFB8B8B5);
  static const Color textHint = Color(0xFF85878A);

  // Status colors remain distinct from the brand color.
  static const Color success = Color(0xFF59C99A);
  static const Color danger = Color(0xFFEF6464);
  static const Color warning = Color(0xFFE9B86B);
  static const Color info = Color(0xFF77A9E8);

  static const Color divider = Color(0xFF2A2D31);
}
