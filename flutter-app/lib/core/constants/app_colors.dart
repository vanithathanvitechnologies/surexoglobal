import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Primary Brand Colors (Aqua Green #0f766e & Harmonious Tones)
  static const Color primary = Color(0xFF0F766E);
  static const Color primaryDark = Color(0xFF115E59);
  static const Color primaryLight = Color(0xFF14B8A6);
  static const Color primarySurface = Color(0xFFF0FDFA);
  static const Color primaryBorder = Color(0xFF99F6E4);

  // Logo Complementary Accent (Vibrant Blue & Orange from SurexoGlobal logo)
  static const Color logoBlue = Color(0xFF0B58CA);
  static const Color logoOrange = Color(0xFFFF6A00);
  static const Color accentOrange = Color(0xFFFF7A1A);
  static const Color accentOrangeLight = Color(0xFFFFF2E8);

  // Status & Badges
  static const Color success = Color(0xFF10B981);
  static const Color successLight = Color(0xFFE8FDF3);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color errorLight = Color(0xFFFEE2E2);

  // Background & Surfaces
  static const Color background = Color(0xFFF8FAF9);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color inputBg = Color(0xFFF8FAF9);
  static const Color imagePlaceholderBg = Color(0xFFF1F5F3);

  // Neutral & Text Colors
  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF4B5563);
  static const Color textMuted = Color(0xFF9CA3AF);
  static const Color textLight = Color(0xFFD1D5DB);

  // Borders & Dividers
  static const Color border = Color(0xFFE5E7EB);
  static const Color borderLight = Color(0xFFF3F4F6);
  static const Color divider = Color(0xFFE5E7EB);

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF0F766E), Color(0xFF115E59)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient heroCardGradient = LinearGradient(
    colors: [Color(0xFFF0FDFA), Color(0xFFCCFBF1)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient promoBannerGradient = LinearGradient(
    colors: [Color(0xFF0F766E), Color(0xFF134E4A)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );
}
