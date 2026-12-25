import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/utils/app_files.dart';
import '../../../core/utils/date_utils.dart';
import '../../../domain/entities/milestone.dart';
import '../../shared/state/soldiers_controller.dart';
import '../milestone_text.dart';

/// The last milestone, 100%, in the list: not a row like the rest but a
/// small copy of the discharge-day card — the picture behind Home (his photo,
/// or the app's own), "welcome home" in gold, the day's title and its date.
/// Dimmed with a lock until the day comes; once reached, [onTap] opens the
/// discharge-day card itself.
class FinaleMilestoneCard extends ConsumerWidget {
  const FinaleMilestoneCard({super.key, required this.milestone, this.onTap});

  final Milestone milestone;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final gold = scheme.primary;
    final unlocked = milestone.unlocked;
    final photoPath = ref.watch(activeSoldierProvider)?.photoPath;
    final hasPhoto = AppFiles.exists(photoPath);

    final date = AppDateUtils.formatLong(milestone.estimatedDate);
    final daysLeft =
        AppDateUtils.daysBetween(DateTime.now(), milestone.estimatedDate);
    final dateLine = unlocked
        ? AppStrings.milestoneOpenedOn(date)
        : '${AppStrings.milestoneOpensOn(date)} · '
              '${AppStrings.milestoneInDays(daysLeft)}';
    const shadow = [Shadow(color: Color(0x99000000), blurRadius: 8)];

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSizes.radiusLg),
      child: Material(
        color: scheme.surfaceContainerHighest,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 168,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Grey and darker while locked, so it reads as still to come.
                ColorFiltered(
                  colorFilter: unlocked
                      ? const ColorFilter.mode(
                          Colors.transparent,
                          BlendMode.dst,
                        )
                      : const ColorFilter.matrix([
                          0.2126, 0.7152, 0.0722, 0, 0, //
                          0.2126, 0.7152, 0.0722, 0, 0, //
                          0.2126, 0.7152, 0.0722, 0, 0, //
                          0, 0, 0, 1, 0, //
                        ]),
                  child: Image(
                    image: hasPhoto
                        ? FileImage(File(photoPath!))
                        : const AssetImage(AppAssets.defaultBackground),
                    fit: BoxFit.cover,
                    // The card is wide and short, and in a portrait photo
                    // the face sits in the upper part: show the top of the
                    // picture, a little below its very edge, so the head
                    // lands in the card instead of the middle of the body.
                    alignment: const Alignment(0, -0.7),
                    filterQuality: FilterQuality.medium,
                    excludeFromSemantics: true,
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.15, 1],
                      colors: [
                        Colors.black.withValues(alpha: unlocked ? 0.05 : 0.35),
                        Colors.black.withValues(alpha: unlocked ? 0.75 : 0.85),
                      ],
                    ),
                  ),
                ),
                // The 100% badge and the state, top right.
                Positioned(
                  top: AppSizes.sm,
                  right: AppSizes.sm,
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSizes.sm,
                          vertical: AppSizes.xxs,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(
                            AppSizes.radiusPill,
                          ),
                          border: Border.all(
                            color: (unlocked ? gold : Colors.white)
                                .withValues(alpha: 0.5),
                          ),
                        ),
                        child: Text(
                          '${milestone.value}%',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: unlocked ? gold : Colors.white70,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSizes.xs),
                      Icon(
                        unlocked
                            ? Icons.verified_rounded
                            : Icons.lock_outline_rounded,
                        size: 20,
                        color: Colors.white,
                        shadows: shadow,
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: AppSizes.md,
                  right: AppSizes.md,
                  bottom: AppSizes.sm,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.shareCompletedTitle.toUpperCase(),
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: unlocked ? gold : Colors.white70,
                          letterSpacing: 2,
                          shadows: shadow,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        milestone.displayTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontFamily: theme.textTheme.displaySmall?.fontFamily,
                          fontFamilyFallback:
                              theme.textTheme.displaySmall?.fontFamilyFallback,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          shadows: shadow,
                        ),
                      ),
                      const SizedBox(height: AppSizes.xxs),
                      // One line, whatever the screen width, as on the
                      // other cards.
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          dateLine,
                          maxLines: 1,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.85),
                            shadows: shadow,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
