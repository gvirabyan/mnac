import 'package:flutter/material.dart';

import '../../../core/constants/app_sizes.dart';

/// A full-width button filled with [gradient], its label (and [leading]
/// mark, if any) in white. Sized and shaped like the app's filled buttons,
/// and dimmed while [onPressed] is null.
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.gradient,
    required this.label,
    required this.onPressed,
    this.leading,
  });

  final Gradient gradient;
  final String label;
  final VoidCallback? onPressed;

  /// Shown before [label], at icon size, painted white by the caller.
  final Widget? leading;

  /// The app's filled buttons are this tall (see the theme).
  static const double _height = 56;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppSizes.radiusMd);
    return Opacity(
      opacity: onPressed == null ? 0.6 : 1,
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: Ink(
          height: _height,
          decoration: BoxDecoration(gradient: gradient),
          child: InkWell(
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.md),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (leading case final leading?) ...[
                    leading,
                    const SizedBox(width: AppSizes.xs),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context)
                          .textTheme
                          .labelLarge
                          ?.copyWith(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
