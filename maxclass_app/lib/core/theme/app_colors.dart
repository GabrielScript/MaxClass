import 'package:flutter/material.dart';

class AppColors {
  // Brand Colors (compartilhados entre temas)
  static const Color primaryGold = Color(0xFFD4AF37);
  static const Color error = Color(0xFFFF453A);

  // ─── Dark Theme ─────────────────────────────────────────────────────────
  static const Color onPrimary = Color(0xFF121212);

  static const Color background = Color(0xFF0F0F0F);
  static const Color surface = Color(0xFF1C1C1E);
  static const Color surfaceVariant = Color(0xFF2C2C2E);

  static const Color onBackground = Color(0xFFF5F5F5);
  static const Color onSurface = Color(0xFFAEAEB2);

  // ─── Light Theme ────────────────────────────────────────────────────────
  static const Color lightOnPrimary = Color(0xFFFFFFFF);

  static const Color lightBackground = Color(0xFFF8F8F8);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceVariant = Color(0xFFEEEEEE);

  static const Color lightOnBackground = Color(0xFF1A1A1A);
  static const Color lightOnSurface = Color(0xFF6E6E73);

  static const Color lightError = Color(0xFFD32F2F);

  // Gradients
  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFFFD700), // Light Gold
      Color(0xFFB8860B), // Dark Gold
    ],
  );
}
