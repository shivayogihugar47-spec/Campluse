import 'package:flutter/material.dart';

class AppColors {
  // ── Emergency Redesign Palette ───────────────────────────────────────────
  static const Color emergencyNavy    = Color(0xFF0A1128);
  static const Color emergencyPurple  = Color(0xFF1E1B3E);
  static const Color sosCoral         = Color(0xFFFF6B6B);
  static const Color sosRed           = Color(0xFFE63946);
  static const Color sosRedDeep       = Color(0xFFDC2626);
  static const Color sosSuccess       = Color(0xFF10B981);
  static const Color sosProgress      = Color(0xFF06FFA5);

  static const LinearGradient emergencyGradient = LinearGradient(
    colors: [emergencyNavy, emergencyPurple],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const Color primary = Color(0xFF0F172A);
  static const Color accent  = Color(0xFF6366F1);
  
  // ── Existing Semantic Status ────────────────────────────────────────────────────────
  static const Color success = Color(0xFF059669); // Emerald
  static const Color danger  = Color(0xFFDC2626); // Red
  static const Color warning = Color(0xFFD97706); // Amber
  static const Color info    = Color(0xFF0284C7); // Sky Blue

  // ── Neutral Surfaces ───────────────────────────────────────────────────────
  static const Color background         = Color(0xFFF8FAFC); 
  static const Color scaffoldBackground = Color(0xFFF8FAFC);
  static const Color surface            = Color(0xFFFFFFFF);
  static const Color border             = Color(0xFFE2E8F0);
  static const Color borderLight        = Color(0xFFF1F5F9);
  
  // ── Refined Typography ─────────────────────────────────────────────────────
  static const Color textPrimary   = Color(0xFF0F172A); // Slate 900
  static const Color textSecondary = Color(0xFF475569); // Slate 600
  static const Color textMuted     = Color(0xFF94A3B8); // Slate 400
  static const Color textCoral     = Color(0xFF1E1B4B); // Same as primary for headers

  // ── Professional Gradients (Subtle) ────────────────────────────────────────
  static const LinearGradient subtleGradient = LinearGradient(
    colors: [Color(0xFF1E1B4B), Color(0xFF3730A3)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ── Elevation & Depth (Minimalist) ─────────────────────────────────────────
  static List<BoxShadow> get premiumShadow => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.03),
      blurRadius: 10,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> get softShadow => premiumShadow;

  static List<BoxShadow> get blueShadow => [
    BoxShadow(
      color: accent.withValues(alpha: 0.08),
      blurRadius: 15,
      offset: const Offset(0, 6),
    ),
  ];
}
