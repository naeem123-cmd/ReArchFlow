import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // 🎨 BRAND
  static const Color primary = Color(0xFFFF8C42);   // orange (CTA)
  static const Color accent = Color(0xFF3AAFA9);    // teal

  // ✨ AMBIENT GLOW COLORS (new — inspired by reference: soft blue/purple/teal light)
  static const Color glowBlue = Color(0xFF4C8DFF);
  static const Color glowPurple = Color(0xFF8B5CF6);
  static const Color glowTeal = Color(0xFF2DD4BF);

  // 🌌 BACKGROUNDS — darker & richer than before
  static const Color scaffold = Color(0xFF0A0D14);
  static const Color scaffoldDeep = Color(0xFF060810);

  static const List<Color> authGradient = [
    Color(0xFF05070C),
    Color(0xFF0B0F1A),
    Color(0xFF0F1420),
  ];

  static const List<Color> headerGradient = [
    Color(0xFF141A2A),
    Color(0xFF1E3A4B),
  ];

  // 🧊 GLASS / CARD — true-const, used with real BackdropFilter blur now
  static const Color card = Color(0x1AFFFFFF);        // white @ ~10%
  static const Color glass = Color(0x14FFFFFF);       // white @ ~8%
  static const Color glassBorder = Color(0x33FFFFFF); // white @ ~20%

  // ✍️ TEXT
  static const Color white = Colors.white;
  static const Color textPrimary = Colors.white;
  static const Color textSecondary = Colors.white70;
  static const Color textHint = Colors.white38;

  // 🚦 STATUS
  static const Color success = Color(0xFF4ADE80);
  static const Color danger = Color(0xFFFF5C5C);
  static const Color warning = Color(0xFFFFC542);
  static const Color info = Color(0xFF60A5FA);

  static const Color divider = Colors.white12;
}