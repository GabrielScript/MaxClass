import 'package:flutter/material.dart';

class AppColors {
  // Brand Colors
  static const Color primaryGold = Color(0xFFD4AF37);
  static const Color onPrimary = Color(0xFF121212);
  
  static const Color background = Color(0xFF0F0F0F);
  static const Color surface = Color(0xFF1C1C1E);
  static const Color surfaceVariant = Color(0xFF2C2C2E);

  static const Color onBackground = Color(0xFFF5F5F5);
  static const Color onSurface = Color(0xFFAEAEB2);
  
  static const Color error = Color(0xFFFF453A); // Used for record button and errors
  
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
