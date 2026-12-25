import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/router/app_router.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/di/providers.dart';
import '../../core/l10n/app_language.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_gradients.dart';
import '../../domain/entities/app_settings.dart';
import '../../services/notification_service.dart';
import '../../services/pro_service.dart';
import '../../services/push_service.dart';
import '../pro/pro_sheet.dart';
import '../shared/animations/attention_shine.dart';
import '../shared/state/diary_controller.dart';
import '../shared/state/settings_controller.dart';
import '../shared/state/soldiers_controller.dart';
import '../shared/state/theme_providers.dart' show kDarkOnly;
import '../shared/widgets/glass_card.dart';
import '../shared/widgets/gradient_scaffold.dart';
import '../shared/widgets/instagram_glyph.dart';
import '../shared/widgets/postcard_dialog.dart';
import 'about_screen.dart';
import 'widgets/option_segments.dart';
import 'widgets/settings_tile.dart';

/// Settings tab: language, theme, notifications, local backup/restore/reset,
/// privacy/about, and feedback.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(appPageRoute(screen));
  }

  void _snack(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _backup(BuildContext context, WidgetRef ref) async {
    final result = await ref.read(backupDataProvider)();
    if (!context.mounted) return;
    await result.fold((path) async {
      _snack(context, AppStrings.backupDone);
      await SharePlus.instance.share(
        ShareParams(files: [XFile(path)], subject: AppStrings.appName),
      );
    }, (_) async => _snack(context, AppStrings.errorGeneric));
  }

  Future<void> _restore(BuildContext context, WidgetRef ref) async {
    final result = await ref.read(restoreDataProvider)();
    if (!context.mounted) return;
    await result.fold((restored) async {
      if (!restored) return; // no file picked
      ref.read(diaryControllerProvider.notifier).reload();
      await ref.read(soldiersControllerProvider.notifier).reload();
      await ref.read(settingsControllerProvider.notifier).reload();
      if (context.mounted) _snack(context, AppStrings.restoreDone);
    }, (_) async => _snack(context, AppStrings.restoreFailed));
  }

  Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => PostcardDialog(
        icon: Icons.delete_outline_rounded,
        tone: PostcardTone.danger,
        title: AppStrings.resetConfirmTitle,
        body: AppStrings.resetConfirmBody,
        actions: [
          PostcardAction(
            label: AppStrings.delete,
            primary: true,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          PostcardAction(
            label: AppStrings.cancel,
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(settingsControllerProvider.notifier).resetToDefaults();
    ref.read(diaryControllerProvider.notifier).clearAll();
    await ref.read(soldiersControllerProvider.notifier).clearAll();
    // RootGate switches to onboarding automatically.
  }

  Future<void> _feedback() async {
    final uri = Uri(
      scheme: 'mailto',
      query:
          'subject=${Uri.encodeComponent('${AppStrings.appName} — ${AppStrings.settingsFeedback}')}',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  /// Opened outside the app, so the Instagram app takes it when installed.
  Future<void> _openInstagram(String url) =>
      launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GradientScaffold(
      appBar: AppBar(title: Text(AppStrings.settingsTitle)),
      body: ListView(
        // Extra bottom inset so the last tile scrolls clear of the floating
        // glass nav bar (the shell uses extendBody: true).
        padding: EdgeInsets.fromLTRB(
          AppSizes.screenPadding,
          AppSizes.md,
          AppSizes.screenPadding,
          AppSizes.xxl + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          if (proAvailable) ...[
            const _ProGroup(),
            const SizedBox(height: AppSizes.lg),
          ],
          const _LanguageGroup(),
          const SizedBox(height: AppSizes.lg),
          // The theme picker is hidden while the app is dark-only (see
          // [kDarkOnly]); it comes back as soon as that is turned off.
          if (!kDarkOnly) ...[
            const _ThemeGroup(),
            const SizedBox(height: AppSizes.lg),
          ],
          const _NotificationsGroup(),
          const SizedBox(height: AppSizes.lg),
          _Group(
            children: [
              SettingsTile(
                icon: Icons.backup_outlined,
                title: AppStrings.settingsBackup,
                onTap: () => _backup(context, ref),
              ),
              const _Divider(),
              SettingsTile(
                icon: Icons.restore_outlined,
                title: AppStrings.settingsRestore,
                onTap: () => _restore(context, ref),
              ),
              const _Divider(),
              SettingsTile(
                icon: Icons.delete_forever_outlined,
                title: AppStrings.settingsReset,
                destructive: true,
                onTap: () => _confirmReset(context, ref),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.lg),
          _Group(
            children: [
              SettingsTile(
                icon: Icons.info_outline_rounded,
                title: AppStrings.settingsAbout,
                onTap: () => _push(context, const AboutScreen()),
                trailing: const _Chevron(),
              ),
              const _Divider(),
              SettingsTile(
                icon: Icons.mail_outline_rounded,
                title: AppStrings.settingsFeedback,
                onTap: _feedback,
              ),
              if (AppStrings.instagramUrl case final url?) ...[
                const _Divider(),
                SettingsTile(
                  // In Instagram's own colours, not the theme's.
                  leading: (_, size) => InstagramGlyph(size: size),
                  title: AppStrings.settingsInstagram,
                  onTap: () => _openInstagram(url),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Opens the Pro offer, or says that Pro is already bought.
///
/// Until it is bought, the offer is a banner in the app's sunset at the top
/// of the settings, with a light sweeping across it now and then, so it is
/// seen rather than read past as one more row. Once bought it settles into
/// an ordinary row.
class _ProGroup extends ConsumerWidget {
  const _ProGroup();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owned = ref.watch(proProvider);
    if (owned) {
      return _Group(
        children: [
          SettingsTile(
            icon: Icons.workspace_premium_outlined,
            title: AppStrings.proOwned,
          ),
        ],
      );
    }
    return const _ProBanner();
  }
}

class _ProBanner extends StatelessWidget {
  const _ProBanner();

  static const _pink = Color(0xFFD63384);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(AppSizes.radiusLg);
    return AttentionShine(
      period: const Duration(milliseconds: 4500),
      delay: const Duration(seconds: 1),
      lightStrength: 0.6,
      pop: 0.02,
      // No coloured glow under it: the app keeps halos out, the sunset and
      // the passing light are enough.
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: const BoxDecoration(gradient: AppGradients.sunset),
          child: InkWell(
            onTap: () => showProSheet(context),
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.md),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.22),
                    ),
                    child: const Icon(
                      Icons.block_rounded,
                      color: Colors.white,
                      size: AppSizes.iconMd,
                    ),
                  ),
                  const SizedBox(width: AppSizes.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppStrings.proTitle,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          AppStrings.proBannerSubtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSizes.sm),
                  Container(
                    width: 32,
                    height: 32,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                    ),
                    child: const Icon(
                      Icons.chevron_right_rounded,
                      color: _pink,
                      size: 22,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Theme picker, inlined here rather than behind a personalization screen:
/// it is the only app-level visual preference, so a whole sub-page for one
/// control was more navigation than it was worth.
class _ThemeGroup extends ConsumerWidget {
  const _ThemeGroup();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final mode = ref.watch(
      settingsControllerProvider.select((s) => s.themeMode),
    );

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.palette_outlined,
                color: theme.colorScheme.primary,
                size: AppSizes.iconMd,
              ),
              const SizedBox(width: AppSizes.md),
              Text(AppStrings.persTheme, style: theme.textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: AppSizes.md),
          OptionSegments<AppThemeMode>(
            selected: mode,
            onChanged: ref
                .read(settingsControllerProvider.notifier)
                .setThemeMode,
            options: [
              SegmentOption(AppThemeMode.system, AppStrings.persThemeSystem),
              SegmentOption(AppThemeMode.light, AppStrings.persThemeLight),
              SegmentOption(AppThemeMode.dark, AppStrings.persThemeDark),
            ],
          ),
        ],
      ),
    );
  }
}

/// Language picker. The choice is stored and kept from then on; only a fresh
/// install follows the phone's language.
class _LanguageGroup extends ConsumerWidget {
  const _LanguageGroup();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final language = ref.watch(
      settingsControllerProvider.select((s) => s.language),
    );

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.translate_rounded,
                color: theme.colorScheme.primary,
                size: AppSizes.iconMd,
              ),
              const SizedBox(width: AppSizes.md),
              Text(
                AppStrings.settingsLanguage,
                style: theme.textTheme.titleMedium,
              ),
            ],
          ),
          const SizedBox(height: AppSizes.md),
          OptionSegments<AppLanguage>(
            selected: language,
            onChanged: ref
                .read(settingsControllerProvider.notifier)
                .setLanguage,
            options: [
              for (final l in AppLanguage.values)
                SegmentOption(l, AppStrings.languageName(l)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: EdgeInsets.zero,
      child: Column(children: children),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      indent: AppSizes.md,
      endIndent: AppSizes.md,
      color: Theme.of(context).colorScheme.outline,
    );
  }
}

class _Chevron extends StatelessWidget {
  const _Chevron();

  @override
  Widget build(BuildContext context) {
    return Icon(
      Icons.chevron_right_rounded,
      color: Theme.of(context).colorScheme.outline,
    );
  }
}

/// Notifications: a single master toggle, no sub-options.
///
/// Turning it on only records the setting once the OS actually allows
/// notifications — otherwise the switch would sit in the "on" position while
/// every notification is silently blocked. Because the switch renders straight
/// off the stored setting, a refusal leaves it visibly off. Changes are picked
/// up by the sync listener in [MainShell], which re-schedules the daily
/// reminder and milestone alerts.
///
/// Permission is chased in three steps, because the system prompt is a
/// one-time offer — twice on Android, once on iOS — after which requesting it
/// again returns false without showing anything:
///
///  1. Ask the OS what it currently allows, rather than trusting the stored
///     setting: the user may have granted or revoked it from the settings app
///     since the last time we looked.
///  2. Request, which raises the system dialog while the OS still has one to
///     raise. This is what gives a first-launch refusal a second chance.
///  3. Once it is refused for good, put up our own dialog and offer the only
///     route left: the app's notification settings in the OS. A flag records
///     that we sent the user there, so [MainShell] can finish the job on
///     resume if they came back having allowed it.
class _NotificationsGroup extends ConsumerWidget {
  const _NotificationsGroup();

  Future<void> _toggle(BuildContext context, WidgetRef ref, bool value) async {
    final notifier = ref.read(settingsControllerProvider.notifier);
    if (!value) {
      await notifier.setNotificationsEnabled(false);
      return;
    }

    final notifications = ref.read(notificationServiceProvider);
    var granted = await notifications.hasPermission();
    // Only worth asking while the OS might still show its dialog; after a
    // final refusal the request returns false without putting anything on
    // screen, which is exactly the case step three below handles.
    if (!granted) granted = await notifications.requestPermissions();
    if (!granted) {
      if (!context.mounted) return;
      await _offerSystemSettings(context, ref);
      return;
    }

    // The daily reminder is the point of the toggle, so it comes on with it
    // rather than hiding behind a second switch.
    await notifier.update(
      (s) => s.copyWith(notificationsEnabled: true, dailyReminderEnabled: true),
    );

    // Last, and deliberately not awaited: on iOS joining the topic waits on
    // APNs for up to twenty seconds. The switch renders off the stored
    // setting, so awaiting this left it sitting dead in the "off" position
    // for the whole wait, exactly as if the tap had done nothing.
    unawaited(ref.read(pushServiceProvider).ensureSubscribed());
  }

  /// Explains that the OS is blocking notifications and offers to open its
  /// settings, the only place a refused permission can still be granted.
  Future<void> _offerSystemSettings(BuildContext context, WidgetRef ref) async {
    final open =
        await showDialog<bool>(
          context: context,
          builder: (context) => PostcardDialog(
            icon: Icons.notifications_off_outlined,
            title: AppStrings.notifBlockedTitle,
            body: AppStrings.notifBlockedBody,
            actions: [
              PostcardAction(
                label: AppStrings.notifOpenSettings,
                primary: true,
                onPressed: () => Navigator.of(context).pop(true),
              ),
              PostcardAction(
                label: AppStrings.cancel,
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ],
          ),
        ) ??
        false;
    if (!open) return;

    // Recorded before the jump, not after: the app can be backgrounded the
    // instant the settings screen appears.
    await ref
        .read(sharedPreferencesProvider)
        .setBool(notificationsPendingEnableKey, true);

    final opened = await ref
        .read(notificationServiceProvider)
        .openSystemSettings();
    if (opened || !context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(AppStrings.notifSettingsUnavailable)),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(
      settingsControllerProvider.select((s) => s.notificationsEnabled),
    );

    return GlassCard(
      padding: EdgeInsets.zero,
      child: SwitchListTile(
        secondary: Icon(
          Icons.notifications_outlined,
          color: Theme.of(context).colorScheme.primary,
        ),
        title: Text(AppStrings.notifEnable),
        value: enabled,
        onChanged: (v) => _toggle(context, ref, v),
      ),
    );
  }
}
