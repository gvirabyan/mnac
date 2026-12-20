import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/constants/app_sizes.dart';
import '../../core/l10n/app_strings.dart';
import '../../domain/entities/milestone.dart';
import '../milestones/milestone_text.dart';
import '../../domain/entities/service_progress.dart';
import '../../domain/entities/soldier_profile.dart';
import '../../services/story_share_service.dart';
import '../../services/widget_to_image.dart';
import '../shared/animations/attention_shine.dart';
import '../shared/widgets/gradient_scaffold.dart';
import '../shared/widgets/instagram_glyph.dart';
import '../shared/widgets/primary_button.dart';
import 'share_card.dart';

/// Shows a preview of the shareable [ShareCard] and lets the user export it as
/// an image via the system share sheet.
///
/// Takes a [ServiceProgress] snapshot captured at open time so the preview does
/// not tick (and stays stable while being captured). Pass a [milestone] to
/// preview and share the achievement card instead of the plain countdown,
/// and a [quote] to put the day's text on the card.
class ShareCardScreen extends StatefulWidget {
  const ShareCardScreen({
    super.key,
    required this.profile,
    required this.progress,
    this.milestone,
    this.quote,
  });

  final SoldierProfile profile;
  final ServiceProgress progress;
  final Milestone? milestone;
  final String? quote;

  @override
  State<ShareCardScreen> createState() => _ShareCardScreenState();
}

class _ShareCardScreenState extends State<ShareCardScreen> {
  final GlobalKey _boundaryKey = GlobalKey();
  static const _storyShare = StoryShareService();
  bool _busy = false;

  /// The caption that goes out with the image, naming the milestone when the
  /// card is about one.
  String get _caption {
    final days = widget.progress.daysRemaining < 0
        ? 0
        : widget.progress.daysRemaining;
    final milestone = widget.milestone;
    return milestone == null
        ? AppStrings.shareText(days)
        : AppStrings.milestoneShareText(
            milestone.displayTitle,
            days,
          );
  }

  /// Shares through the system sheet (Instagram included, among everything
  /// else that accepts an image).
  Future<void> _share() => _run((path) async {
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(path)],
            text: _caption,
            subject: AppStrings.appName,
          ),
        );
      });

  /// Opens the Instagram Stories composer directly. Falls back to the system
  /// sheet whenever that is not possible — Instagram missing, no Meta App ID
  /// configured — so the button never dead-ends.
  Future<void> _shareToStory() => _run((path) async {
        final opened = await _storyShare.shareToInstagramStory(path);
        if (opened || !mounted) return;
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(path)],
            text: _caption,
            subject: AppStrings.appName,
          ),
        );
      });

  /// Captures the card once, then hands the file to [action], with the busy
  /// flag and error reporting shared by both buttons.
  Future<void> _run(Future<void> Function(String path) action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action(await captureBoundaryToPng(_boundaryKey));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppStrings.shareFailed)),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(title: Text(AppStrings.shareTitle)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.screenPadding),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  // Rounded only for the preview — the clip sits outside the
                  // boundary, so the captured story image stays full-bleed.
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                    child: FittedBox(
                      fit: BoxFit.contain,
                      // The boundary wraps the natural-size card so it is
                      // captured at full resolution regardless of the preview
                      // scaling.
                      child: RepaintBoundary(
                        key: _boundaryKey,
                        child: ShareCard(
                          profile: widget.profile,
                          progress: widget.progress,
                          milestone: widget.milestone,
                          quote: widget.quote,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSizes.lg),
              // Without a Meta App ID the direct path always falls back to the
              // system sheet, so a button promising "Instagram Stories" would
              // just look broken. Hide it until an ID is configured; it comes
              // back on its own once one is set.
              if (_storyShare.isConfigured) ...[
                // Shines while idle, so the one-tap path to Stories is the
                // one people notice first.
                AttentionShine(
                  enabled: !_busy,
                  period: const Duration(seconds: 4),
                  delay: const Duration(milliseconds: 800),
                  lightStrength: 0.55,
                  pop: 0.04,
                  child: _InstagramStoryButton(
                    onPressed: _busy ? null : _shareToStory,
                  ),
                ),
                const SizedBox(height: AppSizes.sm),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _share,
                    icon: const Icon(Icons.ios_share_rounded,
                        size: AppSizes.iconSm),
                    label: Text(AppStrings.shareButton),
                  ),
                ),
              ] else
                PrimaryButton(
                  label: AppStrings.shareButton,
                  icon: _busy ? null : Icons.ios_share_rounded,
                  onPressed: _busy ? null : _share,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The "Instagram Stories" button, dressed as Instagram: its gradient, with
/// the mark and label in white. Otherwise sized and shaped like the app's
/// filled buttons. Dimmed while [onPressed] is null.
class _InstagramStoryButton extends StatelessWidget {
  const _InstagramStoryButton({required this.onPressed});

  final VoidCallback? onPressed;

  static const _gradient = LinearGradient(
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
          decoration: const BoxDecoration(gradient: _gradient),
          child: InkWell(
            onTap: onPressed,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const InstagramGlyph(size: AppSizes.iconSm, color: Colors.white),
                const SizedBox(width: AppSizes.xs),
                Text(
                  AppStrings.shareToInstagramStory,
                  style: Theme.of(context)
                      .textTheme
                      .labelLarge
                      ?.copyWith(color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
