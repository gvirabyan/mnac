import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/app_links.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/app_files.dart';

/// A 9:16 story card carrying one message from the bell: its title large,
/// its text under it, over the same picture as Home (the soldier's photo, or
/// the default one) darkened for reading, signed with
/// the Mnac wordmark and the Instagram handle (a picture can hold no
/// tappable link, so the handle tells where to find the app).
///
/// Fixed logical size like [ShareCard], so a capture at ratio 3 lands on
/// exactly 1080x1920; the preview scales it down with a [FittedBox].
class AnnouncementShareCard extends StatelessWidget {
  const AnnouncementShareCard({
    super.key,
    required this.title,
    required this.body,
    this.photoPath,
  });

  final String title;
  final String body;

  /// The active soldier's photo; the default background when null or gone.
  final String? photoPath;

  static const Size size = Size(360, 640);

  /// Story apps lay their own chrome over the top and bottom; everything
  /// meaningful stays inside these insets.
  static const EdgeInsets _safeArea = EdgeInsets.fromLTRB(36, 92, 36, 116);

  /// The dove alone on a transparent ground, set on the icon's beige here.
  static const _logoAsset = 'assets/icon/icon_foreground.png';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const ink = AppColors.offWhite;
    final hasTitle = title.isNotEmpty;
    final hasBody = body.isNotEmpty;
    final hasPhoto = AppFiles.exists(photoPath);
    // Short messages are set large; a long one steps down so it still fits.
    final long = (title.length + body.length) > 160;

    return SizedBox(
      width: size.width,
      height: size.height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image(
            image: hasPhoto
                ? FileImage(File(photoPath!))
                : const AssetImage(AppAssets.defaultBackground),
            fit: BoxFit.cover,
          ),
          // Darker than the countdown card's scrim: here the text runs long
          // and sits mid-picture, so it needs the photo further back.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xB3000000),
                  Color(0x99000000),
                  Color(0xE6000000),
                ],
                stops: [0, 0.45, 1],
              ),
            ),
          ),
          // The splash's apricot light, low behind the text.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.15),
                radius: 0.9,
                colors: [
                  AppColors.apricot.withValues(alpha: 0.17),
                  AppColors.apricot.withValues(alpha: 0.06),
                  AppColors.apricot.withValues(alpha: 0),
                ],
                stops: const [0, 0.5, 1],
              ),
            ),
          ),
          Padding(
            padding: _safeArea,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // The Mnac dove on the app icon's beige disc, so it reads
                // as the app's badge over any photo.
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                    // The app icon's own beige ground (background_color_ios).
                    color: Color(0xFFE0D3BE),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x40000000),
                        blurRadius: 10,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Image.asset(
                    _logoAsset,
                    width: 44,
                    height: 44,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.medium,
                    semanticLabel: AppStrings.appName,
                  ),
                ),
                const Spacer(),
                if (hasTitle)
                  Text(
                    title,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontSize: long ? 26 : 32,
                      color: AppColors.apricot,
                      fontWeight: FontWeight.w700,
                      height: 1.15,
                    ),
                  ),
                if (hasTitle && hasBody) const SizedBox(height: AppSizes.md),
                if (hasBody)
                  Text(
                    body,
                    maxLines: long ? 12 : 9,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontSize: hasTitle ? (long ? 16 : 18) : 22,
                      color: ink.withValues(alpha: 0.9),
                      height: 1.4,
                    ),
                  ),
                const Spacer(),
                Container(height: 1, color: ink.withValues(alpha: 0.15)),
                const SizedBox(height: AppSizes.md),
                Row(
                  children: [
                    SvgPicture.asset(
                      'assets/svg/splash_wordmark.svg',
                      width: 86,
                      semanticsLabel: AppStrings.appName,
                    ),
                    const Spacer(),
                    Text(
                      AppLinks.instagramHandle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontSize: 14,
                        color: ink.withValues(alpha: 0.7),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
