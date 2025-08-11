import 'package:flutter/material.dart';

class AppColors {
  // Primary Colors - Vibrant Purple-Blue
  static const Color primary = Color(0xFF6366F1);
  static const Color primaryLight = Color(0xFF818CF8);
  static const Color primaryDark = Color(0xFF4F46E5);

  // Secondary Colors - Emerald Green
  static const Color secondary = Color(0xFF10B981);
  static const Color secondaryLight = Color(0xFF34D399);
  static const Color secondaryDark = Color(0xFF059669);

  // Accent Colors - Coral/Orange
  static const Color accent = Color(0xFFFF6B6B);
  static const Color accentLight = Color(0xFFFF8E8E);
  static const Color accentDark = Color(0xFFEE5A52);

  // Status Colors
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFFBBF24);
  static const Color error = Color(0xFFEF4444);
  static const Color info = Color(0xFF3B82F6);

  // Background Colors
  static const Color background = Color(0xFFFAFAFA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF5F5F5);

  // Text Colors
  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF4B5563);
  static const Color textTertiary = Color(0xFF6B7280);
  static const Color textDisabled = Color(0xFF9CA3AF);

  // Border Colors
  static const Color border = Color(0xFFE5E7EB);
  static const Color borderLight = Color(0xFFF3F4F6);

  // Shadow Colors
  static const Color shadow = Color(0x1A6366F1);
  static const Color shadowLight = Color(0x0D6366F1);

  // Gradient Colors - Stunning Combinations
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, primaryDark],
  );

  static const LinearGradient secondaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [secondary, secondaryDark],
  );

  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [accent, accentDark],
  );

  // Success Gradient - NEW
  static const LinearGradient successGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [success, secondaryDark],
  );

  // My Favorite Special Gradients ✨
  static const LinearGradient sunsetGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF6366F1), Color(0xFFFF6B6B)],
  );

  static const LinearGradient oceanGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF10B981), Color(0xFF6366F1)],
  );

  static const LinearGradient modernGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF818CF8), Color(0xFF34D399), Color(0xFFFF8E8E)],
    stops: [0.0, 0.5, 1.0],
  );

  static const LinearGradient vibrantGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF6366F1), Color(0xFF4F46E5), Color(0xFF10B981)],
    stops: [0.0, 0.6, 1.0],
  );

  static const LinearGradient dreamyGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF818CF8), Color(0xFFFF6B6B)],
  );

  static const LinearGradient freshGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF34D399), Color(0xFF10B981)],
  );

  static const LinearGradient warmGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF8E8E), Color(0xFFFBBF24)],
  );

  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFAFAFA), Color(0xFFF0F0F0)],
  );

  // Beautiful Color Variants
  static const Color indigo = Color(0xFF6366F1);
  static const Color lightIndigo = Color(0xFF818CF8);
  static const Color emerald = Color(0xFF10B981);
  static const Color lightEmerald = Color(0xFF34D399);
  static const Color coral = Color(0xFFFF6B6B);
  static const Color lightCoral = Color(0xFFFF8E8E);
  static const Color amber = Color(0xFFFBBF24);
  static const Color lightAmber = Color(0xFFFDE047);

  // Neutral Variants
  static const Color coolGray = Color(0xFF6B7280);
  static const Color warmGray = Color(0xFF78716C);
  static const Color lightGray = Color(0xFFF3F4F6);
  static const Color extraLightGray = Color(0xFFFAFAFA);

  // Special Effect Colors
  static const Color glassmorphism = Color(0x1AFFFFFF);
  static const Color overlay = Color(0x80000000);
}