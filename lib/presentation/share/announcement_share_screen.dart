import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/constants/app_links.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_gradients.dart';
import '../../services/story_share_service.dart';
import '../../services/widget_to_image.dart';
import '../shared/animations/attention_shine.dart';
import '../shared/state/soldiers_controller.dart';
import '../shared/widgets/gradient_button.dart';
import '../shared/widgets/gradient_scaffold.dart';
import '../shared/widgets/instagram_glyph.dart';
import '../shared/widgets/primary_button.dart';
import 'announcement_share_card.dart';

/// Previews one message from the bell as an [AnnouncementShareCard] and
/// shares it: to Instagram Stories, or through the system sheet with a
/// caption that carries the message and the app's download link.
class AnnouncementShareScreen extends ConsumerStatefulWidget {
  const AnnouncementShareScreen({
    super.key,
    required this.title,
    required this.body,
  });

  final String title;
  final String body;

  @override
  ConsumerState<AnnouncementShareScreen> createState() =>
      _AnnouncementShareScreenState();
}

class _AnnouncementShareScreenState
    extends ConsumerState<AnnouncementShareScreen> {
  final GlobalKey _boundaryKey = GlobalKey();
  static const _storyShare = StoryShareService();
  bool _busy = false;

  /// The message, then where it came from with a link that can be tapped:
  /// messengers show it under the picture.
  String get _caption => [
    if (widget.title.isNotEmpty) widget.title,
    if (widget.body.isNotEmpty) widget.body,
    AppStrings.announcementShareFrom(AppLinks.download),
  ].join('\n\n');

  Future<void> _shareSheet(String path) => SharePlus.instance.share(
    ShareParams(
      files: [XFile(path)],
      text: _caption,
      subject: AppStrings.appName,
    ),
  );

  Future<void> _share() => _run(_shareSheet);

  /// Straight to the Stories composer, falling back to the system sheet
  /// when that cannot open (Instagram missing, say).
  Future<void> _shareToStory() => _run((path) async {
    final opened = await _storyShare.shareToInstagramStory(path);
    if (opened || !mounted) return;
    await _shareSheet(path);
  });

  Future<void> _run(Future<void> Function(String path) action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action(await captureBoundaryToPng(_boundaryKey));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(AppStrings.shareFailed)));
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
                  // Rounded only in the preview; the captured image stays
                  // full-bleed.
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: RepaintBoundary(
                        key: _boundaryKey,
                        child: AnnouncementShareCard(
                          title: widget.title,
                          body: widget.body,
                          photoPath: ref
                              .watch(activeSoldierProvider)
                              ?.photoPath,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSizes.lg),
              if (_storyShare.isConfigured) ...[
                AttentionShine(
                  enabled: !_busy,
                  period: const Duration(seconds: 4),
                  delay: const Duration(milliseconds: 800),
                  lightStrength: 0.55,
                  pop: 0.04,
                  child: GradientButton(
                    gradient: AppGradients.instagram,
                    label: AppStrings.shareToInstagramStory,
                    leading: const InstagramGlyph(
                      size: AppSizes.iconSm,
                      color: Colors.white,
                    ),
                    onPressed: _busy ? null : _shareToStory,
                  ),
                ),
                const SizedBox(height: AppSizes.sm),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _share,
                    icon: const Icon(
                      Icons.ios_share_rounded,
                      size: AppSizes.iconSm,
                    ),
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
