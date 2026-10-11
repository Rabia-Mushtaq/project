import 'package:flutter/material.dart';

class AppDimensions {
  // Spacing Scale
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double base = 16.0;
  static const double lg = 20.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;
  static const double xxxl = 48.0;

  // Touch Ergonomics (Min 48dp)
  static const double minTouchTarget = 48.0;
  static const double iconButtonSize = 48.0;
  static const double buttonHeight = 52.0;
  static const double inputHeight = 56.0;

  // Radius Tokens
  static const double radiusXs = 6.0;
  static const double radiusSm = 10.0;
  static const double radiusMd = 14.0;
  static const double radiusLg = 18.0;
  static const double radiusXl = 24.0;
  static const double radiusFull = 999.0;

  // Card Borders & Elevations
  static const double borderWidth = 1.0;
  static const double cardElevation = 0.0;

  // Insets
  static const EdgeInsets screenPadding = EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0);
  static const EdgeInsets cardPadding = EdgeInsets.all(16.0);
  static const EdgeInsets modalPadding = EdgeInsets.fromLTRB(20.0, 16.0, 20.0, 32.0);
}
