import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/theme/app_gradients.dart';
import '../../../core/utils/app_files.dart';

/// A [Scaffold] with a premium gradient background, plus an optional
/// user-selected background image rendered subtly beneath the content.
class GradientScaffold extends StatelessWidget {
  const GradientScaffold({
    super.key,
    required this.body,
    this.appBar,
    this.bottomNavigationBar,
    this.floatingActionButton,
    this.backgroundImagePath,
    this.extendBodyBehindAppBar = false,
  });

  final Widget body;
  final PreferredSizeWidget? appBar;
  final Widget? bottomNavigationBar;
  final Widget? floatingActionButton;
  final String? backgroundImagePath;
  final bool extendBodyBehindAppBar;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final gradient =
        isDark ? AppGradients.darkBackground : AppGradients.lightBackground;
    final hasImage = AppFiles.exists(backgroundImagePath);

    return Scaffold(
      // Match the gradient's top colour (instead of transparent) so the strip
      // behind the transparent AppBar isn't the route's black backdrop — which
      // made the dark back button / title invisible in light mode.
      backgroundColor: gradient.colors.first,
      extendBodyBehindAppBar: extendBodyBehindAppBar,
      appBar: appBar,
      bottomNavigationBar: bottomNavigationBar,
      floatingActionButton: floatingActionButton,
      body: DecoratedBox(
        decoration: BoxDecoration(gradient: gradient),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // The window's light from above: a soft glow of the accent at
            // the top of the screen, fading out by its middle.
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -1.2),
                  radius: 1.1,
                  colors: [
                    Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: isDark ? 0.16 : 0.12),
                    Theme.of(context).colorScheme.primary.withValues(alpha: 0),
                  ],
                  stops: const [0, 0.6],
                ),
              ),
            ),
            if (hasImage)
              Opacity(
                opacity: isDark ? 0.18 : 0.12,
                child: Image.file(
                  File(backgroundImagePath!),
                  fit: BoxFit.cover,
                ),
              ),
            _BackdropScope(child: body),
          ],
        ),
      ),
    );
  }
}

/// Gives the screen's frosted cards ([GlassCard]) one shared backdrop, so
/// the engine blurs what is behind them once rather than once per card.
/// Each screen keeps its own key for as long as it lives: two screens seen
/// together mid-transition must not share one, or their overlapping cards
/// would show a single blur.
class _BackdropScope extends StatefulWidget {
  const _BackdropScope({required this.child});

  final Widget child;

  @override
  State<_BackdropScope> createState() => _BackdropScopeState();
}

class _BackdropScopeState extends State<_BackdropScope> {
  final _key = BackdropKey();

  @override
  Widget build(BuildContext context) =>
      BackdropGroup(backdropKey: _key, child: widget.child);
}
