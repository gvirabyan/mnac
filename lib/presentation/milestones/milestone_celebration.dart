import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/router/app_router.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_gradients.dart';
import '../../core/utils/app_files.dart';
import '../../core/utils/date_utils.dart';
import '../../domain/entities/milestone.dart';
import 'milestone_text.dart';
import '../home/home_controller.dart';
import '../share/share_card_screen.dart';
import '../shared/animations/attention_shine.dart';
import '../shared/state/soldiers_controller.dart';
import '../shared/widgets/instagram_glyph.dart';
import '../shared/widgets/primary_button.dart';
import '../../services/story_share_service.dart';
import '../../services/widget_to_image.dart';
import '../song/song_player_controller.dart';

/// Shows the milestone dialog with confetti and haptics.
///
/// Set [alreadyReached] for a milestone the user reached earlier today rather
/// than in this very moment: the same dialog, opened quietly — the day's
/// achievement is worth showing again on the next app open, but it is no
/// longer news.
Future<void> showMilestoneCelebration(
  BuildContext context,
  Milestone milestone, {
  bool alreadyReached = false,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierColor: Colors.black.withValues(alpha: 0.5),
    builder: (_) => _MilestoneCelebration(
      milestone: milestone,
      alreadyReached: alreadyReached,
    ),
  );
}

/// Whether the 100% card is open with its own song. The song of the day
/// holds back meanwhile, so the two never play over each other.
bool finaleSongOpen = false;

class _MilestoneCelebration extends ConsumerStatefulWidget {
  const _MilestoneCelebration({
    required this.milestone,
    required this.alreadyReached,
  });

  final Milestone milestone;
  final bool alreadyReached;

  @override
  ConsumerState<_MilestoneCelebration> createState() =>
      _MilestoneCelebrationState();
}

class _MilestoneCelebrationState extends ConsumerState<_MilestoneCelebration> {
  late final ConfettiController _confetti = ConfettiController(
    duration: const Duration(seconds: 2),
  );

  /// The two party poppers of the 100% card, fired from the bottom corners.
  late final ConfettiController _popLeft = ConfettiController(
    duration: const Duration(milliseconds: 350),
  );
  late final ConfettiController _popRight = ConfettiController(
    duration: const Duration(milliseconds: 350),
  );

  /// The discharge-day song, from the app's own files; null on other cards.
  AudioPlayer? _finaleSong;
  AppLifecycleListener? _lifecycle;

  @override
  void initState() {
    super.initState();
    // Confetti and a jolt in the hand are for the moment it happens. A recap
    // of something already reached today opens without either.
    if (!widget.alreadyReached) {
      _confetti.play();
      HapticFeedback.heavyImpact();
    }
    if (_isFinale) {
      // After the first frame: stopping the song of the day changes provider
      // state, which is not allowed while the tree builds.
      WidgetsBinding.instance.addPostFrameCallback((_) => _playFinaleSong());
      _firePoppers();
      _checkInstagram();
    }
  }

  /// Pops both corners together just after the card lands, three times in
  /// a row, like a volley. Every showing of the day gets them, unlike the
  /// falling confetti; none when the system asks for no motion.
  ///
  /// The confetti leaves its corner a little every frame, so a burst fired
  /// while frames are being dropped comes out thin. At app launch they are:
  /// the card arrives while Home is still being built and the photo is
  /// being decoded. So the volleys wait until the card has finished sliding
  /// in and its photo is ready, and fire into smooth frames, as they do
  /// when the card is opened from the achievements list.
  Future<void> _firePoppers() async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    final entrance = ModalRoute.of(context)?.animation;
    if (entrance != null && entrance.status != AnimationStatus.completed) {
      final done = Completer<void>();
      void onStatus(AnimationStatus status) {
        if (status == AnimationStatus.completed && !done.isCompleted) {
          done.complete();
        }
      }
      entrance.addStatusListener(onStatus);
      await done.future.timeout(
        const Duration(seconds: 2),
        onTimeout: () {},
      );
      entrance.removeStatusListener(onStatus);
    }
    if (!mounted) return;
    try {
      await precacheImage(
        _finalePicture(ref.read(activeSoldierProvider)?.photoPath),
        context,
      ).timeout(const Duration(seconds: 2));
    } catch (_) {}
    // Two quiet frames after all that, so the first volley lands on a
    // steady frame rate.
    await SchedulerBinding.instance.endOfFrame;
    await SchedulerBinding.instance.endOfFrame;
    for (var volley = 0; volley < 3; volley++) {
      if (!mounted || MediaQuery.of(context).disableAnimations) return;
      _popLeft.play();
      _popRight.play();
      HapticFeedback.heavyImpact();
      await Future<void>.delayed(const Duration(milliseconds: 650));
    }
  }

  /// Any failure just leaves the card silent.
  Future<void> _playFinaleSong() async {
    if (!mounted) return;
    finaleSongOpen = true;
    unawaited(ref.read(songPlayerProvider.notifier).stop());
    final player = _finaleSong = AudioPlayer();
    _lifecycle = AppLifecycleListener(onHide: player.pause);
    try {
      // Only the part before the words, round and round while the card is
      // open: finale_loop.wav is bars two to four of the song (98 bpm), cut
      // just before the voice comes in at 10.2 s, and its last two seconds
      // already fade into the music that leads into its start, so each pass
      // flows into the next with no seam. One file looped by the player
      // from the start: nothing has to switch over mid-song. It fades in,
      // since it opens mid-phrase. just_audio keeps its own copy of an asset
      // by path and never refreshes it, so a changed file must get a new
      // name.
      await player.setAsset('assets/audio/finale_loop.wav');
      await player.setLoopMode(LoopMode.one);
      await player.setVolume(0);
      if (!mounted) return;
      unawaited(player.play());
      for (var step = 1; step <= 10; step++) {
        await Future<void>.delayed(const Duration(milliseconds: 80));
        if (!mounted) return;
        await player.setVolume(step / 10);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _confetti.dispose();
    _popLeft.dispose();
    _popRight.dispose();
    _lifecycle?.dispose();
    if (_finaleSong != null) finaleSongOpen = false;
    _finaleSong?.dispose();
    super.dispose();
  }

  /// The picture part of the 100% card, shared as it is on screen.
  final _finaleKey = GlobalKey();
  bool _sharingFinale = false;

  static const _storyShare = StoryShareService();

  /// Whether the Instagram Stories button shows: only with Instagram on the
  /// phone (and a Meta App ID set). Without it the button could only open
  /// the same sheet as Share, so Share stands alone.
  bool _instagramAvailable = false;

  Future<void> _checkInstagram() async {
    if (!_storyShare.isConfigured) return;
    final available = await _storyShare.isInstagramAvailable();
    if (mounted && available) setState(() => _instagramAvailable = true);
  }

  /// Shares the 100% card itself, the one on screen, as an image through the
  /// system share sheet (Instagram among the rest). The card stays open.
  Future<void> _shareFinale() => _withFinalePicture(_shareSheet);

  /// Opens the Instagram Stories composer with the card as its picture;
  /// falls back to the share sheet when that can't be done (no Instagram).
  Future<void> _shareFinaleToStory() => _withFinalePicture((path) async {
    final opened = await _storyShare.shareToInstagramStory(path);
    if (!opened && mounted) await _shareSheet(path);
  });

  Future<void> _shareSheet(String path) => SharePlus.instance.share(
    ShareParams(
      files: [XFile(path)],
      text: AppStrings.finaleShareText,
      subject: AppStrings.appName,
    ),
  );

  /// Captures the card once and hands the file to [action], with the busy
  /// flag and the error message shared by both buttons.
  Future<void> _withFinalePicture(
    Future<void> Function(String path) action,
  ) async {
    if (_sharingFinale) return;
    setState(() => _sharingFinale = true);
    try {
      final path = await captureBoundaryToPng(
        _finaleKey,
        fileName: 'depitun_finale.png',
      );
      await action(path);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppStrings.shareFailed)),
        );
      }
    } finally {
      if (mounted) setState(() => _sharingFinale = false);
    }
  }

  /// Opens the share-card preview with this milestone printed on the card,
  /// over the soldier's own photo where one is set.
  void _share() {
    final profile = ref.read(activeSoldierProvider);
    final progress = ref.read(serviceProgressProvider);
    if (profile == null || progress == null) return;

    // Replaces the dialog rather than stacking the preview on top of it:
    // returning from the share sheet to a dialog about a milestone just
    // shared reads as the app having lost its place.
    Navigator.of(context)
      ..pop()
      ..push(
        appPageRoute(
          ShareCardScreen(
            profile: profile,
            progress: progress,
            milestone: widget.milestone,
          ),
        ),
      );
  }

  /// The milestone in a few characters, as on its card in the list.
  String get _badge => switch (widget.milestone.kind) {
    MilestoneKind.percent => '${widget.milestone.value}%',
    MilestoneKind.daysServed =>
      '${widget.milestone.value} ${AppStrings.milestoneUnitDays}',
    MilestoneKind.daysRemaining =>
      '${AppStrings.milestoneUnitLeft} ${widget.milestone.value}',
    MilestoneKind.custom => AppStrings.customMilestoneBadge,
  };

  /// The last one, 100%: the discharge day gets its own, larger card.
  bool get _isFinale => widget.milestone.isFinale;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;

    return Stack(
      alignment: Alignment.topCenter,
      children: [
        if (_isFinale)
          Center(
            child: _FinaleCard(
              milestone: widget.milestone,
              onShare: _shareFinale,
              onClose: () => Navigator.of(context).pop(),
              captureKey: _finaleKey,
              sharing: _sharingFinale,
              onStory: _instagramAvailable ? _shareFinaleToStory : null,
            ),
          )
        else
          Center(
            child: Dialog(
              backgroundColor: theme.colorScheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSizes.radiusLg),
              ),
              // Scrollable so the dialog still fits on a short screen at the
              // largest font scale the app offers, instead of overflowing.
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSizes.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // The trophy sits in an accent halo so it reads as an
                    // emblem rather than a loose icon on the surface.
                    Container(
                      width: 108,
                      height: 108,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            accent.withValues(alpha: 0.22),
                            accent.withValues(alpha: 0),
                          ],
                        ),
                      ),
                      alignment: Alignment.center,
                      child:
                          Icon(
                                Icons.emoji_events_rounded,
                                size: 72,
                                color: accent,
                              )
                              .animate()
                              .scale(duration: 500.ms, curve: Curves.elasticOut)
                              .then()
                              .shimmer(duration: 1200.ms),
                    ),
                    const SizedBox(height: AppSizes.md),
                    Text(
                      widget.alreadyReached
                          ? AppStrings.milestoneReachedToday
                          : AppStrings.milestoneReached,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        letterSpacing: 1.6,
                      ),
                    ),
                    const SizedBox(height: AppSizes.sm),
                    // The milestone's name in the app's sunset: the one line
                    // of the dialog that is the news.
                    ShaderMask(
                      blendMode: BlendMode.srcIn,
                      shaderCallback: AppGradients.sunset.createShader,
                      child: Text(
                        widget.milestone.displayTitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSizes.sm),
                    Text(
                      widget.milestone.displayMessage,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSizes.md),
                    Wrap(
                      spacing: AppSizes.xs,
                      runSpacing: AppSizes.xs,
                      alignment: WrapAlignment.center,
                      children: [
                        _Chip(
                          icon: Icons.military_tech_rounded,
                          label: _badge,
                          filled: true,
                        ),
                        _Chip(
                          icon: Icons.event_available_rounded,
                          label: AppDateUtils.formatLong(
                            widget.milestone.estimatedDate,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSizes.xl),
                    PrimaryButton(
                      label: AppStrings.milestoneShare,
                      icon: Icons.ios_share_rounded,
                      onPressed: _share,
                    ),
                    const SizedBox(height: AppSizes.xxs),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(AppStrings.milestoneClose),
                    ),
                  ],
                ),
              ),
            ),
          ),
        // Last in the stack, so the confetti falls over the dialog rather
        // than behind it; it ignores touches so the buttons still work.
        IgnorePointer(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confetti,
              blastDirection: math.pi / 2,
              emissionFrequency: 0.05,
              numberOfParticles: 20,
              maxBlastForce: 24,
              minBlastForce: 8,
              gravity: 0.25,
              colors: _confettiColors,
            ),
          ),
        ),
        if (_isFinale) ...[
          _popper(_popLeft, Alignment.bottomLeft, -math.pi / 3),
          _popper(_popRight, Alignment.bottomRight, -2 * math.pi / 3),
        ],
      ],
    );
  }

  static const _confettiColors = [
    Color(0xFFF2A900),
    Color(0xFFD90012),
    Color(0xFF0033A0),
    Colors.white,
  ];

  /// The poppers of the 100% card: the flag's red, blue and orange only.
  static const _popperColors = [
    Color(0xFFD90012),
    Color(0xFF0033A0),
    Color(0xFFF2A800),
  ];

  /// One popper: a short hard burst from a corner, up and in toward the
  /// card, falling back over it.
  Widget _popper(ConfettiController c, Alignment corner, double direction) {
    return IgnorePointer(
      child: Align(
        alignment: corner,
        child: ConfettiWidget(
          confettiController: c,
          blastDirectionality: BlastDirectionality.directional,
          blastDirection: direction,
          emissionFrequency: 1,
          numberOfParticles: 60,
          maxBlastForce: 110,
          minBlastForce: 50,
          gravity: 0.25,
          particleDrag: 0.05,
          minimumSize: const Size(14, 7),
          maximumSize: const Size(28, 14),
          colors: _popperColors,
        ),
      ),
    );
  }
}

/// The discharge day, as a big postcard: the soldier first — the picture
/// behind Home (his photo, or the app's own when he has none) across the top,
/// a small gold "welcome home" over his name and the dates of the service
/// under it — then the blessing, the three numbers of the service (days,
/// months, 100%), and the share and close buttons. Each step down is clearly
/// smaller than the one above, so nothing competes with the name.
class _FinaleCard extends ConsumerWidget {
  const _FinaleCard({
    required this.milestone,
    required this.onShare,
    required this.onClose,
    required this.captureKey,
    required this.sharing,
    this.onStory,
  });

  final Milestone milestone;
  final VoidCallback onShare;
  final VoidCallback onClose;

  /// The boundary around the card's picture part, captured when sharing.
  final GlobalKey captureKey;

  /// True while the picture is being made and handed to the share sheet.
  final bool sharing;

  /// Shares the picture straight to Instagram Stories; null hides the button.
  final VoidCallback? onStory;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final soldier = ref.watch(activeSoldierProvider);
    final name = soldier?.name?.trim() ?? '';
    final still = MediaQuery.of(context).disableAnimations;
    final cardColor = scheme.surfaceContainerHighest;
    // The message opens with "nothing is left" and closes with the blessing;
    // only the blessing is shown, so the picture keeps its room.
    final (opener, blessing) = _splitFirstSentence(milestone.displayMessage);
    final headline = blessing.isEmpty ? opener : blessing;
    // Read once: the numbers are final on this day and need no ticking.
    final progress = ref.read(serviceProgressProvider);
    // Short and faint, so the three numbers read as one line, not a table.
    final rule = Center(
      child: SizedBox(
        height: 24,
        child: VerticalDivider(
          width: 1,
          color: Colors.white.withValues(alpha: 0.12),
        ),
      ),
    );

    final statStyle = theme.textTheme.headlineSmall?.copyWith(
      fontSize: 22,
      fontWeight: FontWeight.w700,
      color: scheme.primary,
      height: 1.1,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    // Each number runs up from zero once the lines have risen in; the
    // tabular figures keep it from jittering as it counts. Shown at its
    // value straight away when the system asks for no motion.
    Widget stat(int value, String unit, {String suffix = ''}) => Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSizes.xxs),
        child: Column(
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(
                begin: still ? value.toDouble() : 0,
                end: value.toDouble(),
              ),
              duration: still
                  ? Duration.zero
                  : const Duration(milliseconds: 2200),
              curve: const Interval(0.35, 1, curve: Curves.easeOutCubic),
              builder: (context, v, _) =>
                  Text('${v.round()}$suffix', style: statStyle),
            ),
            const SizedBox(height: 1),
            Text(
              unit,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 12,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSizes.lg,
        vertical: AppSizes.lg,
      ),
      backgroundColor: cardColor,
      surfaceTintColor: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Everything but the buttons is the picture that gets shared:
            // the boundary is captured as is, on the card's own colour.
            Flexible(
              child: RepaintBoundary(
                key: captureKey,
                child: ColoredBox(
                  color: cardColor,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
            // The band: the picture behind Home, his name large across
            // its foot. It gives up height on a short screen, so the card
            // always fits without scrolling.
            Flexible(
              child: SizedBox(
                height: 330,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // The photo stops a few points short of the band's foot,
                    // so however it moves, none of it can reach the seam
                    // with the text below and show there as a thin line.
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 0,
                      bottom: 8,
                      child: ClipRect(
                        child: Image(
                          image: _finalePicture(soldier?.photoPath),
                          fit: BoxFit.cover,
                          filterQuality: FilterQuality.medium,
                          excludeFromSemantics: true,
                        )
                        .animate(autoPlay: !still, value: still ? 1 : 0)
                        .scale(
                          begin: const Offset(1.08, 1.08),
                          end: const Offset(1, 1),
                          duration: 2400.ms,
                          curve: Curves.easeOutCubic,
                        )
                        // Then it keeps breathing: a slow zoom in and back,
                        // so the picture never sits dead still.
                        .animate(
                          autoPlay: !still,
                          onPlay: (c) => c.repeat(reverse: true),
                        )
                        .scale(
                          begin: const Offset(1, 1),
                          end: const Offset(1.05, 1.05),
                          duration: 9.seconds,
                          curve: Curves.easeInOut,
                        ),
                      ),
                    ),
                    // Melts the band into the card, so the name sits on calm
                    // dark whatever the photo holds.
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: const [0.3, 0.68, 0.9, 1],
                            colors: [
                              cardColor.withValues(alpha: 0),
                              cardColor.withValues(alpha: 0.8),
                              cardColor,
                              cardColor,
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: AppSizes.lg,
                      right: AppSizes.lg,
                      bottom: AppSizes.xs,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // What the day is, small and gold above the name
                          // it belongs to.
                          Text(
                            AppStrings.shareCompletedTitle.toUpperCase(),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: scheme.primary,
                              letterSpacing: 2.4,
                              shadows: const [
                                Shadow(color: Color(0x99000000), blurRadius: 8),
                              ],
                            ),
                          )
                              // A band of light runs across it every few
                              // seconds, like sun on gold.
                              .animate(
                                autoPlay: !still,
                                onPlay: (c) => c.repeat(),
                              )
                              // The sweep fills the first 40% of each
                              // 4 s loop; the rest is a pause.
                              .shimmer(
                                delay: 1200.ms,
                                duration: 4.seconds,
                                curve: const Interval(
                                  0,
                                  0.4,
                                  curve: Curves.easeInOut,
                                ),
                                color: Colors.white,
                              ),
                          const SizedBox(height: AppSizes.xxs),
                          Text(
                            // No name given: the day's own title.
                            name.isNotEmpty ? name : milestone.displayTitle,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.displaySmall?.copyWith(
                              fontSize: 36,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              height: 1.1,
                              letterSpacing: -0.4,
                              shadows: const [
                                Shadow(
                                  color: Color(0x66000000),
                                  offset: Offset(0, 2),
                                  blurRadius: 12,
                                ),
                              ],
                            ),
                          ),
                          // The whole service, first day to last, under the
                          // name: this card is the keepsake of those dates.
                          if (progress != null) ...[
                            const SizedBox(height: AppSizes.xxs),
                            Text(
                              '${AppDateUtils.formatNumeric(progress.start)} — '
                              '${AppDateUtils.formatNumeric(progress.end)}',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 13,
                                color: Colors.white.withValues(alpha: 0.8),
                                letterSpacing: 0.4,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                                shadows: const [
                                  Shadow(
                                    color: Color(0x99000000),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      )
                              .animate(autoPlay: !still, value: still ? 1 : 0)
                              .fadeIn(delay: 250.ms, duration: 600.ms)
                              .moveY(
                                begin: 10,
                                end: 0,
                                delay: 250.ms,
                                duration: 600.ms,
                                curve: Curves.easeOutCubic,
                              ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.lg,
                AppSizes.xxs,
                AppSizes.lg,
                AppSizes.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: _rise(still, [
                  // The blessing, in the serif of the name.
                  Text(
                    headline,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontFamily: theme.textTheme.displaySmall?.fontFamily,
                      fontFamilyFallback:
                          theme.textTheme.displaySmall?.fontFamilyFallback,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: scheme.onSurface,
                      height: 1.3,
                    ),
                  ),
                  if (progress != null) ...[
                    const SizedBox(height: AppSizes.sm),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSizes.xs,
                      ),
                      child: IntrinsicHeight(
                        child: Row(
                          children: [
                            stat(
                              progress.totalDays,
                              AppStrings.milestoneUnitDays,
                            ),
                            rule,
                            stat(
                              progress.monthsServed,
                              AppStrings.finaleMonths,
                            ),
                            rule,
                            stat(100, AppStrings.finaleDone, suffix: '%'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ]),
              ),
            ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.xl,
                0,
                AppSizes.xl,
                AppSizes.xs,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: _rise(still, delay: 600.ms, [
                  // Shines now and then once the numbers have counted up, so
                  // sharing the day is the step people notice.
                  AttentionShine(
                    period: const Duration(seconds: 5),
                    delay: const Duration(milliseconds: 2800),
                    lightStrength: 0.5,
                    pop: 0.03,
                    enabled: !sharing,
                    child: FilledButton.icon(
                      onPressed: sharing ? null : onShare,
                      icon: const Icon(Icons.ios_share_rounded, size: 16),
                      label: Text(AppStrings.finaleShare),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(40),
                        padding: EdgeInsets.zero,
                        shape: const StadiumBorder(),
                        textStyle: theme.textTheme.labelLarge?.copyWith(
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                  // Straight to the Stories composer, dressed as Instagram:
                  // its gradient, the mark in white. Only there when
                  // Instagram is on the phone.
                  if (onStory != null) ...[
                    const SizedBox(height: AppSizes.xxs + 2),
                    Opacity(
                      opacity: sharing ? 0.6 : 1,
                      child: Material(
                        color: Colors.transparent,
                        shape: const StadiumBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: Ink(
                          height: 40,
                          decoration: const BoxDecoration(
                            gradient: AppGradients.instagram,
                          ),
                          child: InkWell(
                            onTap: sharing ? null : onStory,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const InstagramGlyph(
                                  size: 16,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: AppSizes.xs),
                                Text(
                                  AppStrings.shareToInstagramStory,
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    fontSize: 14,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                  TextButton(
                    onPressed: onClose,
                    style: TextButton.styleFrom(
                      minimumSize: const Size.fromHeight(36),
                      padding: EdgeInsets.zero,
                      shape: const StadiumBorder(),
                      foregroundColor: scheme.onSurfaceVariant,
                      textStyle: theme.textTheme.labelLarge?.copyWith(
                        fontSize: 13,
                      ),
                    ),
                    child: Text(AppStrings.milestoneClose),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The picture at the top of the 100% card: the soldier's photo, or the
/// app's own when he has none. Decoded at the card's size rather than the
/// camera's, which keeps it quick to show (and the card's launch smooth).
ImageProvider _finalePicture(String? photoPath) {
  final ImageProvider source =
      AppFiles.exists(photoPath)
      ? FileImage(File(photoPath!))
      : const AssetImage(AppAssets.defaultBackground);
  return ResizeImage.resizeIfNeeded(1200, null, source);
}

/// The card's lines coming in one after another, just after the name; all
/// at once when the system asks for no motion.
List<Widget> _rise(
  bool still,
  List<Widget> children, {
  Duration delay = const Duration(milliseconds: 450),
}) => still
    ? children
    : children
          .animate(interval: 70.ms, delay: delay)
          .fadeIn(duration: 450.ms)
          .moveY(
            begin: 8,
            end: 0,
            duration: 450.ms,
            curve: Curves.easeOutCubic,
          );

/// [text] cut after its first sentence (an Armenian "։" or a full stop
/// followed by a space); all of it, and an empty rest, when it has one.
(String, String) _splitFirstSentence(String text) {
  final end = RegExp(r'[։.](?=\s)').firstMatch(text);
  if (end == null) return (text.trim(), '');
  return (text.substring(0, end.end).trim(), text.substring(end.end).trim());
}

/// A small pill carrying one fact about the milestone: what it counts, and
/// the day it fell on.
class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.label, this.filled = false});

  final IconData icon;
  final String label;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final foreground = filled ? accent : theme.colorScheme.onSurfaceVariant;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.sm,
        vertical: AppSizes.xxs,
      ),
      decoration: BoxDecoration(
        color: filled
            ? accent.withValues(alpha: 0.14)
            : theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        border: filled
            ? Border.all(color: accent.withValues(alpha: 0.4))
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: AppSizes.iconSm, color: foreground),
          const SizedBox(width: AppSizes.xxs),
          Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(color: foreground),
          ),
        ],
      ),
    );
  }
}
