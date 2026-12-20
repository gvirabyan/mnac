import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Reusable premium gradients for backgrounds and accent glows.
abstract final class AppGradients {
  AppGradients._();

  /// Soft warm background for light theme.
  static const LinearGradient lightBackground = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [AppColors.surfaceLight, AppColors.beige],
  );

  /// Deep, calm background for dark theme.
  static const LinearGradient darkBackground = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [AppColors.surfaceDark, AppColors.charcoalDeep],
  );

  /// A subtle glow built from an accent color, for hero cards.
  static RadialGradient accentGlow(Color accent) => RadialGradient(
        center: Alignment.topCenter,
        radius: 1.1,
        colors: [
          accent.withValues(alpha: 0.22),
          accent.withValues(alpha: 0.0),
        ],
      );

  /// The app's own sunset — violet through pink and coral into the apricot
  /// accent — for the few places that should stand out: buying Pro, the
  /// unread dot on the bell, a reached milestone. Close to Instagram's
  /// gradient in spirit, but not it: that one stays for Instagram itself.
  static const LinearGradient sunset = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      Color(0xFF8A3FD1),
      Color(0xFFD63384),
      Color(0xFFF0643C),
      AppColors.apricot,
    ],
  );

  /// Instagram's own gradient, only for things that lead into Instagram.
  static const LinearGradient instagram = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      Color(0xFF833AB4),
      Color(0xFFC13584),
      Color(0xFFE1306C),
      Color(0xFFFD1D1D),
      Color(0xFFF77737),
    ],
  );

  /// Sweep used by the circular countdown progress arc.
  static SweepGradient countdownSweep(Color accent) => SweepGradient(
        startAngle: 0,
        endAngle: 3.1415926 * 2,
        colors: [
          accent.withValues(alpha: 0.85),
          accent,
          accent.withValues(alpha: 0.85),
        ],
      );
}
