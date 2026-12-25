import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_sizes.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/utils/date_utils.dart';
import '../../domain/entities/announcement.dart';
import '../shared/state/announcements_provider.dart';
import '../shared/widgets/app_loading.dart';
import '../shared/widgets/empty_state.dart';
import '../../app/router/app_router.dart';
import '../share/announcement_share_screen.dart';
import '../shared/animations/attention_shine.dart';
import '../shared/widgets/gradient_scaffold.dart';

/// History of every broadcast push, newest first. Reached from the bell on
/// Home.
///
/// Opening it marks everything shown as seen, which clears the bell's dot;
/// the entries that were new on arrival keep their dot until the screen is
/// left, so the user can still tell which ones they had missed.
class AnnouncementsScreen extends ConsumerStatefulWidget {
  const AnnouncementsScreen({super.key});

  @override
  ConsumerState<AnnouncementsScreen> createState() =>
      _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends ConsumerState<AnnouncementsScreen> {
  /// What had been seen before this visit; entries newer than it are new.
  late final DateTime? _seenBefore = ref.read(announcementsSeenProvider);

  @override
  void initState() {
    super.initState();
    // Whatever becomes visible while the screen is open counts as seen —
    // including one the gate releases when its push lands.
    ref.listenManual(announcementsProvider, (_, _) => _markSeen());
    ref.listenManual(announcementGateProvider, (_, _) => _markSeen());
    _markSeen();
  }

  void _markSeen() {
    final list = ref.read(announcementsProvider).value;
    if (list == null) return;
    final visible = ref.read(announcementGateProvider).visible(list);
    if (visible.isEmpty) return;
    ref.read(announcementsSeenProvider.notifier).markSeen(visible.first.sentAt);
  }

  @override
  Widget build(BuildContext context) {
    final gate = ref.watch(announcementGateProvider);
    final announcements = ref
        .watch(announcementsProvider)
        .whenData(gate.visible);

    return GradientScaffold(
      appBar: AppBar(title: Text(AppStrings.announcementsTitle)),
      body: switch (announcements) {
        AsyncData(value: final list) when list.isEmpty => EmptyState(
          icon: Icons.notifications_active_outlined,
          title: AppStrings.announcementsEmpty,
          subtitle: AppStrings.announcementsEmptySubtitle,
        ),
        AsyncData(value: final list) => _AnnouncementList(
          items: list,
          seenBefore: _seenBefore,
        ),
        AsyncError() => EmptyState(
          icon: Icons.cloud_off_rounded,
          title: AppStrings.announcementsError,
          subtitle: AppStrings.announcementsErrorSubtitle,
        ),
        _ => const AppLoading(),
      },
    );
  }
}

/// The history as a feed grouped by day: a quiet day label ("Today",
/// "Yesterday", "18 December"), then that day's messages, newest first.
class _AnnouncementList extends StatelessWidget {
  const _AnnouncementList({required this.items, required this.seenBefore});

  final List<Announcement> items;
  final DateTime? seenBefore;

  static DateTime _day(DateTime d) {
    final local = d.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  static String _dayLabel(DateTime day) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final daysAgo = today.difference(day).inDays;
    if (daysAgo <= 0) return AppStrings.announcementsToday;
    if (daysAgo == 1) return AppStrings.announcementsYesterday;
    return day.year == today.year
        ? AppDateUtils.formatDayMonth(day)
        : AppDateUtils.formatLong(day);
  }

  @override
  Widget build(BuildContext context) {
    // Flattened into day labels and cards, so the list stays lazy.
    final rows = <Widget>[];
    DateTime? currentDay;
    for (final item in items) {
      final day = _day(item.sentAt);
      if (day != currentDay) {
        rows.add(_DayLabel(text: _dayLabel(day), first: currentDay == null));
        currentDay = day;
      } else {
        rows.add(const SizedBox(height: AppSizes.xs));
      }
      final seen = seenBefore;
      rows.add(
        _AnnouncementCard(
          announcement: item,
          isNew: seen == null || item.sentAt.isAfter(seen),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.screenPadding,
        AppSizes.xs,
        AppSizes.screenPadding,
        AppSizes.xxl,
      ),
      itemCount: rows.length,
      itemBuilder: (_, index) => rows[index],
    );
  }
}

/// A day's label over its messages: small and quiet, with more room above
/// it than below, so it reads as the start of a group.
class _DayLabel extends StatelessWidget {
  const _DayLabel({required this.text, required this.first});

  final String text;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(
        top: first ? AppSizes.xs : AppSizes.lg,
        bottom: AppSizes.xs,
        left: AppSizes.xxs,
      ),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// One message: its title first with the time small at the right, then the
/// text. A new one carries an accent dot and a thin accent border; one
/// already seen sits back, its text a step quieter.
class _AnnouncementCard extends StatelessWidget {
  const _AnnouncementCard({required this.announcement, required this.isNew});

  final Announcement announcement;
  final bool isNew;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ink = scheme.onSurface;
    // Never null here: the gate keeps out announcements with no text in the
    // app's language.
    final text = announcement.textIn(AppStrings.language)!;
    final hasTitle = text.title.isNotEmpty;
    final hasBody = text.body.isNotEmpty;

    final time = Text(
      AppDateUtils.formatTime(announcement.sentAt.toLocal()),
      style: theme.textTheme.labelSmall?.copyWith(
        color: isNew ? scheme.primary : scheme.onSurfaceVariant,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: ink.withValues(alpha: isNew ? 0.05 : 0.03),
        borderRadius: BorderRadius.circular(AppSizes.radiusCard),
        border: Border.all(
          color: isNew
              ? scheme.primary.withValues(alpha: 0.45)
              : ink.withValues(alpha: 0.06),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSizes.md,
          AppSizes.sm,
          AppSizes.md,
          AppSizes.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isNew) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 7),
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: scheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSizes.xs),
                ],
                Expanded(
                  child: hasTitle
                      ? Text(
                          text.title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            height: 1.3,
                          ),
                        )
                      : Text(
                          text.body,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: isNew ? null : scheme.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                ),
                const SizedBox(width: AppSizes.sm),
                Padding(padding: const EdgeInsets.only(top: 2), child: time),
                // Home's share button, in gold: it shines and pops the same
                // way (still under "reduce motion").
                AttentionShine(
                  pop: 0.25,
                  wiggle: 0.3,
                  popColor: scheme.primary,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 28,
                    ),
                    style: IconButton.styleFrom(
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    tooltip: AppStrings.shareTitle,
                    iconSize: 19,
                    color: scheme.primary,
                    icon: const Icon(Icons.send_rounded),
                    onPressed: () => Navigator.of(context).push(
                      appPageRoute(
                        AnnouncementShareScreen(
                          title: text.title,
                          body: text.body,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (hasTitle && hasBody) ...[
              const SizedBox(height: AppSizes.xxs),
              Text(
                text.body,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isNew ? null : scheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
