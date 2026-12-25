import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router/app_router.dart';
import '../../../core/constants/app_durations.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/di/providers.dart';
import '../../../core/l10n/app_language.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../domain/entities/song.dart';
import '../../shared/state/settings_controller.dart';
import '../../shared/widgets/marquee_text.dart';
import '../../milestones/milestone_celebration.dart';
import '../../song/song_of_the_day_controller.dart';
import '../../song/song_of_the_day_screen.dart';
import '../../song/song_player_controller.dart';
import '../../song/widgets/song_play_button.dart';

/// A slim "now playing" bar under the top row with the song of the day,
/// the same for everyone: play button, title and artist, and a link to the
/// full song in Apple Music or Deezer. Tapping the bar plays or pauses; a hairline
/// along its bottom edge shows the preview's progress.
///
/// Takes the gap between the top row and the countdown with it: while no
/// song is set (or it is still loading) it is just that gap, and the bar
/// slides in when the song arrives.
///
/// Armenian only: in Russian and English there is no bar, the song is not
/// even fetched, and a preview playing when the language changes stops.
///
/// Once a day the preview starts by itself on the first launch, as if the
/// play button had been tapped; every other launch that day, it waits for
/// a tap as before.
///
/// In the debug build (the owner's) the bar always shows and a tap opens
/// [SongOfTheDayScreen] to set the song for everyone; `kDebugMode` is a
/// constant, so release builds leave the picker out entirely.
class SongOfTheDayStrip extends ConsumerStatefulWidget {
  const SongOfTheDayStrip({super.key});

  @override
  ConsumerState<SongOfTheDayStrip> createState() => _SongOfTheDayStripState();
}

class _SongOfTheDayStripState extends ConsumerState<SongOfTheDayStrip> {
  /// The local day the preview last started by itself, as yyyy-mm-dd.
  static const _autoplayDayKey = 'song_autoplay_day';

  /// Checked once per launch, however often the strip rebuilds or remounts.
  static bool _autoplayHandled = false;

  static String _today() {
    final d = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)}';
  }

  /// Presses play on the strip's song on the first launch of the day; once a
  /// day, no more. When it cannot play (no internet, say), it is skipped
  /// quietly: the button goes back to plain play, with no error sign.
  Future<void> _maybeAutoplay(Song song) async {
    if (_autoplayHandled) return;
    _autoplayHandled = true;
    final prefs = ref.read(sharedPreferencesProvider);
    final today = _today();
    if (prefs.getString(_autoplayDayKey) == today) return;
    await prefs.setString(_autoplayDayKey, today);
    // The 100% card plays its own song.
    if (!song.canPreview || finaleSongOpen) return;
    final player = ref.read(songPlayerProvider.notifier);
    await player.toggle(song);
    if (!mounted) return;
    final playback = ref.read(songPlayerProvider);
    if (playback.songId == song.id && playback.failed) await player.stop();
  }

  @override
  Widget build(BuildContext context) {
    final armenian =
        ref.watch(settingsControllerProvider.select((s) => s.language)) ==
        AppLanguage.hy;
    ref.listen(settingsControllerProvider.select((s) => s.language), (_, l) {
      if (l != AppLanguage.hy && ref.read(songPlayerProvider).songId != null) {
        ref.read(songPlayerProvider.notifier).stop();
      }
    });
    // The first answer can be the copy kept on the phone, an older song; the
    // server's follows a moment later. Started in between, the old one would
    // play on under the new title, so whatever plays moves to the song shown.
    ref.listen(songOfTheDayProvider.select((s) => s.value), (old, next) {
      if (old == null || next == null || old.id == next.id) return;
      final playback = ref.read(songPlayerProvider);
      if (playback.songId == old.id && (playback.playing || playback.loading)) {
        ref.read(songPlayerProvider.notifier).toggle(next);
      }
    });
    final song = armenian ? ref.watch(songOfTheDayProvider).value : null;
    if (song != null && !_autoplayHandled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _maybeAutoplay(song);
      });
    }
    return AnimatedSize(
      duration: AppDurations.medium,
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: !armenian || (song == null && !kDebugMode)
          ? const SizedBox(width: double.infinity, height: AppSizes.xl)
          : Padding(
              // Right under the top row, as part of it.
              padding: const EdgeInsets.only(bottom: AppSizes.lg),
              child: _Bar(song: song),
            ),
    );
  }
}

class _Bar extends ConsumerWidget {
  const _Bar({required this.song});

  /// Null only in the debug build, before any song is set.
  final Song? song;

  static const double _height = 36;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final song = this.song;
    final progress = ref.watch(
      songPlayerProvider.select((p) => p.songId == song?.id ? p.progress : 0.0),
    );

    final VoidCallback? onTap;
    if (kDebugMode) {
      onTap = () =>
          Navigator.of(context).push(appPageRoute(const SongOfTheDayScreen()));
    } else if (song != null && song.canPreview) {
      onTap = () => ref.read(songPlayerProvider.notifier).toggle(song);
    } else {
      onTap = null;
    }

    return Material(
      // The same faint shade as the day's text, so it reads over any photo.
      color: isDark
          ? Colors.black.withValues(alpha: 0.18)
          : Colors.white.withValues(alpha: 0.35),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusSm),
        side: BorderSide(color: scheme.onSurface.withValues(alpha: 0.10)),
      ),
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: _height,
          child: Stack(
            children: [
              Row(
                children: [
                  const SizedBox(width: AppSizes.xxs),
                  if (song != null)
                    SongPlayButton(song: song, size: 26)
                  else
                    SizedBox.square(
                      dimension: _height,
                      child: Icon(
                        Icons.music_note_rounded,
                        size: AppSizes.iconSm,
                        color: scheme.primary,
                      ),
                    ),
                  const SizedBox(width: AppSizes.xxs),
                  if (song == null)
                    Expanded(
                      child: Text(
                        AppStrings.songNotChosen,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  else ...[
                    // One line, Telegram-style: the label stays put in the
                    // accent; the title and artist after it run as a ticker
                    // when they don't fit.
                    Text(
                      '${AppStrings.songOfTheDay}  ·  ',
                      maxLines: 1,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.primary,
                      ),
                    ),
                    Expanded(
                      child: MarqueeText(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: song.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            TextSpan(
                              text: '  ·  ${song.artist}',
                              style: TextStyle(color: scheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                  if (song?.storeUrl != null)
                    IconButton(
                      tooltip: openInStoreLabel(song!),
                      iconSize: 16,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 40,
                        height: _height,
                      ),
                      color: scheme.onSurfaceVariant,
                      onPressed: () => openSongInStore(song!),
                      icon: const Icon(Icons.open_in_new_rounded),
                    )
                  else
                    const SizedBox(width: AppSizes.sm),
                ],
              ),
              if (progress > 0)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 2,
                    color: scheme.primary,
                    backgroundColor: Colors.transparent,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
