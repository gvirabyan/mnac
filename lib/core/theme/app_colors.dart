import 'package:flutter/material.dart';

/// Core color palette.
///
/// Inspired by Armenia — warm beige, soft white, charcoal, and flag accents
/// (apricot/gold, red, blue) — deliberately avoiding dark-green military cliché.
abstract final class AppColors {
  AppColors._();

  // Neutrals — light.
  static const Color beige = Color(0xFFF4ECE1);
  static const Color surfaceLight = Color(0xFFFBF8F3);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color charcoal = Color(0xFF1E1B16);
  static const Color mutedLight = Color(0xFF8A8276);
  static const Color outlineLight = Color(0xFFE4DACB);

  // Neutrals — dark: "Apricot Evening", warm browns lit by the gold.
  static const Color nightTop = Color(0xFF1F1812); // top of screen gradients
  static const Color charcoalDeep = Color(0xFF110D09); // bottom of them
  static const Color surfaceDark = Color(0xFF17120E);
  static const Color cardDark = Color(0xFF241C16);
  static const Color offWhite = Color(0xFFF4EADB);
  static const Color mutedDark = Color(0xFFB7A792);
  static const Color outlineDark = Color(0xFF3A2F25);

  // Armenian flag accents.
  static const Color apricot = Color(0xFFF2A900); // primary accent (gold/apricot)
  static const Color flagRed = Color(0xFFD90012);
  static const Color flagBlue = Color(0xFF0033A0);

  // Semantic.
  static const Color success = Color(0xFF4FB87A);
  static const Color danger = Color(0xFFD64545);

  /// Error on the dark surfaces: lighter, so it still reads at 4.5:1.
  static const Color dangerDark = Color(0xFFF0625A);

  // Translucent overlays for glassmorphism.
  static const Color glassLight = Color(0x66FFFFFF);
  static const Color glassDark = Color(0x33FFFFFF);
}
