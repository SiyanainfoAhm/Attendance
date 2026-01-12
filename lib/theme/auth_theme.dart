import 'package:flutter/material.dart';

/// Theme constants for authentication screens
class AuthTheme {
  // Colors
  static const Color primaryStart = Color(0xFF6366F1); // Indigo
  static const Color primaryMid = Color(0xFF3B82F6); // Blue
  static const Color primaryEnd = Color(0xFF06B6D4); // Teal
  
  static const Color backgroundDark = Color(0xFF0F172A); // Deep indigo
  static const Color backgroundLight = Color(0xFF1E293B); // Slate
  
  // Glassmorphism
  static const Color glassBackground = Color.fromRGBO(255, 255, 255, 0.10);
  static const Color glassBorder = Color.fromRGBO(255, 255, 255, 0.18);
  static const double glassBlur = 20.0;
  static const double cardRadius = 28.0;
  
  // TextField
  static const Color textFieldBackground = Color.fromRGBO(255, 255, 255, 0.12);
  static const Color textFieldBorder = Color.fromRGBO(255, 255, 255, 0.18);
  static const Color textFieldBorderFocused = Color.fromRGBO(255, 255, 255, 0.40);
  static const double textFieldRadius = 18.0;
  static const double textFieldHeight = 56.0;
  
  // Text
  static const Color textPrimary = Colors.white;
  static const Color textSecondary = Color.fromRGBO(255, 255, 255, 0.75);
  static const Color textHint = Color.fromRGBO(255, 255, 255, 0.65);
  static const Color textError = Color(0xFFFF6B6B);
  
  // Spacing
  static const double spacingSmall = 8.0;
  static const double spacingMedium = 16.0;
  static const double spacingLarge = 24.0;
  static const double spacingXLarge = 32.0;
  
  // Typography
  static const TextStyle titleStyle = TextStyle(
    fontSize: 34,
    fontWeight: FontWeight.bold,
    letterSpacing: -0.5,
    color: textPrimary,
  );
  
  static const TextStyle subtitleStyle = TextStyle(
    fontSize: 14,
    color: textSecondary,
    height: 1.5,
  );
  
  static const TextStyle labelStyle = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: textSecondary,
    letterSpacing: 0.2,
  );
  
  static const TextStyle errorStyle = TextStyle(
    fontSize: 12,
    color: textError,
  );
  
  // Gradients
  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF4C1D95), // Deep indigo
      Color(0xFF1E3A8A), // Blue
      Color(0xFF0E7490), // Teal
      Color(0xFF0891B2), // Cyan
    ],
    stops: [0.0, 0.4, 0.7, 1.0],
  );
  
  static const LinearGradient buttonGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryStart, primaryMid, primaryEnd],
    stops: [0.0, 0.5, 1.0],
  );
  
  static const LinearGradient darkOverlay = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Colors.transparent,
      Color.fromRGBO(0, 0, 0, 0.3),
    ],
  );
}

