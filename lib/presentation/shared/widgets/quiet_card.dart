import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../core/constants/app_sizes.dart';

/// A calm card: a faint fill and a hairline border, no shadow, so the
/// content carries it. Optionally tappable, with the ripple clipped to the
/// rounded shape, and optionally over a light blur of what is behind it
/// ([blur]).
class QuietCard extends StatelessWidget {
  const QuietCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSizes.md),
    this.onTap,
    this.glow,
    this.blur = 0,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  /// When set, a soft wide shadow in this colour sits under the card.
  final Color? glow;

  /// When above zero, what is behind the card shows through softened by a
  /// blur of this strength (its sigma), so the card lifts off a busy photo
  /// while the photo still reads through it. None by default.
  final double blur;

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    Widget card = Material(
      color: ink.withValues(alpha: 0.03),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusCard),
        side: BorderSide(color: ink.withValues(alpha: 0.06)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
    if (blur > 0) {
      card = ClipRRect(
        borderRadius: BorderRadius.circular(AppSizes.radiusCard),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: card,
        ),
      );
    }
    if (glow == null) return card;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSizes.radiusCard),
        boxShadow: [
          BoxShadow(
            color: glow!,
            blurRadius: 32,
            spreadRadius: -8,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: card,
    );
  }
}
