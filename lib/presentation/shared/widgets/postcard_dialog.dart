import 'package:flutter/material.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/theme/app_colors.dart';

/// Whether a [PostcardDialog] is an ordinary question or asks to destroy
/// something: the colour of its band, icon and main button.
enum PostcardTone { accent, danger }

/// One button of a [PostcardDialog].
class PostcardAction {
  const PostcardAction({
    required this.label,
    required this.onPressed,
    this.primary = false,
  });

  final String label;
  final VoidCallback? onPressed;

  /// The one filled button; the others are quiet text buttons under it.
  final bool primary;
}

/// The app's dialog, shaped like a postcard: a dark band on top lit warm
/// from below, as on the splash screen, carrying the dove or an icon; then
/// the title, the text and the buttons, all centred, the main button filled
/// across the width and the rest quiet under it.
///
/// The band stays dark in the light theme too: it is the card's picture.
class PostcardDialog extends StatelessWidget {
  const PostcardDialog({
    super.key,
    required this.title,
    this.icon,
    this.dove = false,
    this.tone = PostcardTone.accent,
    this.body,
    this.content,
    this.actions = const [],
  }) : assert(icon != null || dove, 'Give the band an icon or the dove.');

  final String title;

  /// Drawn large in the band, unless [dove] is set.
  final IconData? icon;

  /// The Mnac dove in the band, with a row of small stars under it (only
  /// a decoration: they are not a rating control).
  final bool dove;

  final PostcardTone tone;
  final String? body;

  /// Anything else under the text (the language list, say).
  final Widget? content;

  final List<PostcardAction> actions;

  static const double _bandHeight = 132;
  static const _doveAsset = 'assets/icon/icon_foreground.png';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final danger = tone == PostcardTone.danger;
    final light = danger ? scheme.error : AppColors.apricot;
    final primary = actions.where((a) => a.primary);
    final others = actions.where((a) => !a.primary);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSizes.xl,
        vertical: AppSizes.lg,
      ),
      backgroundColor: scheme.surfaceContainerHighest,
      surfaceTintColor: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Band(
              height: _bandHeight,
              light: light,
              danger: danger,
              child: dove
                  ? const _DoveWithStars(asset: _doveAsset)
                  : Icon(icon, size: 54, color: light),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.lg,
                  AppSizes.md,
                  AppSizes.lg,
                  AppSizes.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    if (body != null) ...[
                      const SizedBox(height: AppSizes.xs),
                      Text(
                        body!,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.5,
                        ),
                      ),
                    ],
                    if (content != null) ...[
                      const SizedBox(height: AppSizes.md),
                      content!,
                    ],
                    if (actions.isNotEmpty) const SizedBox(height: AppSizes.md),
                    for (final action in primary)
                      FilledButton(
                        onPressed: action.onPressed,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          shape: const StadiumBorder(),
                          backgroundColor: danger ? scheme.error : null,
                          foregroundColor: danger ? scheme.onError : null,
                          textStyle: theme.textTheme.labelLarge?.copyWith(
                            fontSize: 15,
                          ),
                        ),
                        child: Text(action.label, textAlign: TextAlign.center),
                      ),
                    for (final action in others)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSizes.xxs),
                        child: TextButton(
                          onPressed: action.onPressed,
                          style: TextButton.styleFrom(
                            minimumSize: const Size.fromHeight(44),
                            shape: const StadiumBorder(),
                            foregroundColor: scheme.onSurfaceVariant,
                            textStyle: theme.textTheme.bodyLarge?.copyWith(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          child: Text(
                            action.label,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The dark top of the card, lit from below in [light].
class _Band extends StatelessWidget {
  const _Band({
    required this.height,
    required this.light,
    required this.danger,
    required this.child,
  });

  final double height;
  final Color light;
  final bool danger;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              danger ? const Color(0xFF22140F) : AppColors.nightTop,
              AppColors.charcoalDeep,
            ],
          ),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, 0.2),
              radius: 0.62,
              colors: [
                light.withValues(alpha: danger ? 0.28 : 0.30),
                light.withValues(alpha: 0),
              ],
            ),
          ),
          child: Center(child: child),
        ),
      ),
    );
  }
}

class _DoveWithStars extends StatelessWidget {
  const _DoveWithStars({required this.asset});

  final String asset;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        Image.asset(
          asset,
          width: 112,
          height: 112,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
        ),
        Positioned(
          bottom: -2,
          child: ExcludeSemantics(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < 5; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Icon(
                      Icons.star_rounded,
                      size: 14,
                      color: AppColors.apricot.withValues(alpha: 0.9),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
