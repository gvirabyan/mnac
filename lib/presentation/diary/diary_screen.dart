import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/router/app_router.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/utils/date_utils.dart';
import '../../domain/entities/diary_entry.dart';
import '../../domain/entities/soldier_profile.dart';
import '../calendar/calendar_screen.dart';
import '../shared/state/diary_controller.dart';
import '../shared/state/soldiers_controller.dart';
import '../shared/widgets/empty_state.dart';
import '../shared/widgets/gradient_scaffold.dart';
import '../shared/widgets/quiet_card.dart';
import 'diary_editor_screen.dart';
import 'diary_text.dart';
import 'widgets/diary_photo.dart';

/// Diary tab: the active soldier's entries, newest first, under a card that
/// starts a new one. The calendar opens from the app bar.
class DiaryScreen extends ConsumerWidget {
  const DiaryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final soldier = ref.watch(activeSoldierProvider);
    final entries = ref.watch(diaryEntriesProvider);

    void open([DiaryEntry? entry]) => Navigator.of(context).push(
          appPageRoute<void>(
            DiaryEditorScreen(soldier: soldier!, existing: entry),
          ),
        );

    return GradientScaffold(
      appBar: AppBar(
        title: Text(AppStrings.navDiary),
        actions: [
          IconButton(
            tooltip: AppStrings.calendarTitle,
            icon: const Icon(Icons.calendar_today_outlined),
            onPressed: () => Navigator.of(context).push(
              appPageRoute<void>(const CalendarScreen()),
            ),
          ),
        ],
      ),
      body: soldier == null
          ? EmptyState(
              icon: Icons.auto_stories_outlined,
              title: AppStrings.homeNoSoldierTitle,
              subtitle: AppStrings.homeNoSoldierSubtitle,
            )
          : ListView.separated(
              // Extra bottom inset so the last card scrolls clear of the
              // floating glass nav bar (the shell uses extendBody: true).
              padding: EdgeInsets.fromLTRB(
                AppSizes.screenPadding,
                AppSizes.md,
                AppSizes.screenPadding,
                AppSizes.xxl + MediaQuery.paddingOf(context).bottom,
              ),
              // The write card, then the entries or, without any, a note.
              itemCount: 1 + (entries.isEmpty ? 1 : entries.length),
              separatorBuilder: (_, _) => const SizedBox(height: AppSizes.md),
              itemBuilder: (context, index) {
                if (index == 0) return _WriteCard(onTap: open);
                if (entries.isEmpty) return const _EmptyNote();
                final entry = entries[index - 1];
                return _EntryCard(
                  key: ValueKey(entry.id),
                  soldier: soldier,
                  entry: entry,
                  onTap: () => open(entry),
                );
              },
            ),
    );
  }
}

/// Starts a new entry. Heads the list rather than floating over it, where it
/// would sit under the nav bar.
class _WriteCard extends StatelessWidget {
  const _WriteCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;

    return Material(
      color: accent.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusCard),
        side: BorderSide(color: accent.withValues(alpha: 0.45), width: 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.md),
          child: Row(
            children: [
              Icon(Icons.edit_outlined, color: accent),
              const SizedBox(width: AppSizes.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.diaryWrite,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(color: accent),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppStrings.diaryWriteHint,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyNote extends StatelessWidget {
  const _EmptyNote();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSizes.md),
      child: Text(
        AppStrings.diaryEmpty,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({
    super.key,
    required this.soldier,
    required this.entry,
    required this.onTap,
  });

  final SoldierProfile soldier;
  final DiaryEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final serviceDay = serviceDayText(soldier, entry.date);
    final photos = DiaryEntry.photosEnabled ? entry.photos : const <String>[];

    return QuietCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            AppDateUtils.formatLong(entry.date),
            style: theme.textTheme.titleSmall,
          ),
          if (serviceDay != null)
            Text(serviceDay, style: theme.textTheme.bodySmall),
          if (entry.text.isNotEmpty) ...[
            const SizedBox(height: AppSizes.sm),
            Text(
              entry.text,
              maxLines: 6,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium,
            ),
          ],
          if (photos.length == 1) ...[
            const SizedBox(height: AppSizes.sm),
            AspectRatio(
              aspectRatio: 4 / 3,
              child: DiaryPhoto(name: photos.first, cacheWidth: 1000),
            ),
          ] else if (photos.isNotEmpty) ...[
            const SizedBox(height: AppSizes.sm),
            Row(
              spacing: AppSizes.xs,
              children: [
                for (final name in photos)
                  Expanded(
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: DiaryPhoto(name: name),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
