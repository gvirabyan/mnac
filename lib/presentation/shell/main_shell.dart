import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/providers.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/utils/quote_plan.dart';
import '../../domain/entities/milestone.dart';
import '../../services/app_update_service.dart';
import '../../services/home_widget_service.dart';
import '../../services/interstitial_ad_service.dart';
import '../../services/notification_service.dart';
import '../../services/pro_service.dart';
import '../../services/push_service.dart';
import '../../services/rate_app_service.dart';
import '../diary/diary_screen.dart';
import '../home/home_controller.dart';
import '../home/home_screen.dart';
import '../milestones/milestone_celebration.dart';
import '../milestones/milestones_controller.dart';
import '../pro/pro_sheet.dart';
import '../settings/settings_screen.dart';
import '../shared/state/immersive_controller.dart';
import '../shared/state/settings_controller.dart';
import '../shared/state/soldiers_controller.dart';
import '../statistics/statistics_screen.dart';
import '../shared/widgets/postcard_dialog.dart';
import 'glass_nav_bar.dart';
import 'update_dialog.dart';

/// The main navigation shell: four tabs (Home / Statistics / Diary / Settings)
/// hosted in an [IndexedStack] to preserve each tab's state.
///
/// Also hosts the app-wide milestone celebration listener so a newly reached
/// milestone is celebrated and persisted regardless of the active tab.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell>
    with WidgetsBindingObserver {
  int _index = 0;
  bool _celebrating = false;

  /// Set once a milestone has been shown this launch, so the rating ask
  /// does not pile a second dialog onto it.
  bool _celebratedThisLaunch = false;

  /// Whether the app has been in the background since it last came to the
  /// front. A resume that follows only a system dialog or the pulled-down
  /// notification shade is not a new visit.
  bool _wentAway = false;

  /// How long the launch ad holds off after the day's milestone was shown,
  /// so the celebration is not chased straight off the screen by an ad.
  static const _adDelayAfterMilestone = Duration(seconds: 10);

  /// How long the launch ad holds off after "later" on the update dialog,
  /// so one does not replace the other on screen at once.
  static const _adDelayAfterUpdateLater = Duration(seconds: 5);

  static const _screens = [
    HomeScreen(),
    StatisticsScreen(),
    DiaryScreen(),
    SettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncBackground();
      // Cold-start only — deliberately not repeated on resume, so the ad
      // cadence tracks app opens rather than every foreground/background flip.
      // One thing on screen at a time: the day's milestone first, then the
      // update offer, the ad a while after them, and the Pro offer or the
      // rating ask once the ad is closed. "Update" leaves the app for the store, so it is
      // followed by nothing.
      final rating = ref.read(rateAppServiceProvider);
      final ads = ref.read(interstitialAdServiceProvider);
      final launchRecorded = rating.recordLaunch();
      // Asked of the store right away, answered by the time it is needed.
      final updateCheck = ref.read(appUpdateServiceProvider).check();
      _maybeShowTodaysMilestone().whenComplete(() async {
        if (_celebratedThisLaunch) {
          await Future<void>.delayed(_adDelayAfterMilestone);
          if (!_stillHere) return;
        }
        final update = await _maybeOfferUpdate(updateCheck);
        if (update == UpdateChoice.update) return;
        if (update == UpdateChoice.later) {
          await Future<void>.delayed(_adDelayAfterUpdateLater);
          if (!_stillHere) return;
        }
        final adShown = await ads.maybeShowOnLaunch();
        await launchRecorded;
        // Two dialogs in one launch are enough.
        if (update != null) return;
        if (adShown && await _maybeOfferPro()) return;
        await _maybeAskForRating();
      });
    });
  }

  /// Whether the user is still in the app. Someone who has left is not
  /// followed by the ad: shown in the background it would greet them on
  /// their return.
  bool get _stillHere =>
      mounted &&
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  /// Shows the update dialog when the store has a newer version, and acts
  /// on the answer. Null when there was nothing to offer. A required update
  /// never returns: its dialog stays until the app is updated.
  Future<UpdateChoice?> _maybeOfferUpdate(Future<AppUpdate?> check) async {
    final update = await check;
    if (update == null || !mounted) return null;
    final service = ref.read(appUpdateServiceProvider);
    final choice = await showUpdateDialog(
      context,
      update: update,
      onUpdate: service.startUpdate,
    );
    switch (choice) {
      case UpdateChoice.later:
        await service.snooze(update);
      case UpdateChoice.update:
        await service.startUpdate();
    }
    return choice;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      _wentAway = true;
    }
    // Re-syncing on resume cancels today's reminder once the user opens the app.
    if (state != AppLifecycleState.resumed) return;
    final cameBack = _wentAway;
    _wentAway = false;
    // Permission first: it decides whether the sync has anything to schedule.
    _reconcileNotificationPermission().then((_) => _syncBackground());
    // A milestone crossed while the app sat in the background belongs to the
    // day the user comes back, not to the next cold start.
    _maybeShowTodaysMilestone(newVisit: cameBack);
  }

  /// Brings the app's notification setting back in line with what the OS
  /// actually allows, which can have changed while the app was away.
  ///
  /// Two directions, deliberately not symmetric:
  ///
  /// * Revoked in the system settings — the setting goes off, so the switch
  ///   stops promising reminders that can never be delivered.
  /// * Granted in the system settings — the setting comes on only if the user
  ///   was sent there from the toggle (see [notificationsPendingEnableKey]).
  ///   Otherwise an allowed permission would keep forcing reminders back on
  ///   for someone who simply switched them off in the app.
  Future<void> _reconcileNotificationPermission() async {
    final granted = await ref.read(notificationServiceProvider).hasPermission();
    if (!mounted) return;

    final prefs = ref.read(sharedPreferencesProvider);
    final settings = ref.read(settingsControllerProvider);
    final notifier = ref.read(settingsControllerProvider.notifier);

    if (!granted) {
      if (settings.notificationsEnabled) {
        await notifier.setNotificationsEnabled(false);
      }
      return;
    }

    if (!(prefs.getBool(notificationsPendingEnableKey) ?? false)) return;
    await prefs.remove(notificationsPendingEnableKey);
    if (settings.notificationsEnabled) return;

    await notifier.update(
      (s) => s.copyWith(notificationsEnabled: true, dailyReminderEnabled: true),
    );
    if (!mounted) return;
    unawaited(ref.read(pushServiceProvider).ensureSubscribed());
  }

  Future<void> _syncBackground() async {
    final soldier = ref.read(activeSoldierProvider);
    final settings = ref.read(settingsControllerProvider);
    final quotes = ref.read(quotesProvider).value ?? const <String>[];
    final plan = QuotePlan(ref.read(sharedPreferencesProvider));
    await ref
        .read(notificationServiceProvider)
        .sync(
          soldier: soldier,
          settings: settings,
          quoteFor: (day) => plan.quoteFor(quotes, day),
        );
    final soldiers = ref.read(soldiersControllerProvider).soldiers;
    // The widget always shows list index 0 (Android's "next" button pages
    // from there); reorder so the active soldier — the one whose photo is
    // shown as the app's home background — leads, regardless of storage order.
    final ordered = soldier == null
        ? soldiers
        : [
            ...soldiers.where((s) => s.id == soldier.id),
            ...soldiers.where((s) => s.id != soldier.id),
          ];
    await ref.read(homeWidgetServiceProvider).sync(ordered);
  }

  /// Opens the day's milestone once a day.
  ///
  /// This, rather than [pendingCelebrationProvider], is what shows a milestone
  /// crossed while the app was closed: the listener below only fires on a
  /// change, and a milestone reached overnight is already in place by the time
  /// anything starts listening.
  ///
  /// The discharge day is the exception: its card opens on every visit that
  /// day — each launch and each return from the background ([newVisit]) —
  /// but never over another screen, such as the share card opened from it.
  Future<void> _maybeShowTodaysMilestone({bool newVisit = true}) async {
    if (_celebrating || !mounted) return;

    final milestone = ref.read(todaysMilestoneProvider);
    if (milestone == null) return;

    final tag = _recapTag(milestone);
    if (tag == null) return;
    if (milestone.isFinale) {
      if (!newVisit || ModalRoute.of(context)?.isCurrent == false) return;
    } else {
      final prefs = ref.read(sharedPreferencesProvider);
      if ((prefs.getStringList(milestoneRecapShownKey) ?? const []).contains(
        tag,
      )) {
        return;
      }
    }

    // Anything not yet celebrated is news and gets the full treatment;
    // something already marked is a recap of the day, opened quietly.
    await _celebrate(milestone, alreadyReached: !milestone.justUnlocked);
  }

  Future<void> _celebrate(
    Milestone milestone, {
    bool alreadyReached = false,
  }) async {
    if (_celebrating) return;
    _celebrating = true;
    _celebratedThisLaunch = true;

    // Persist every milestone currently unlocked, not just the one being
    // celebrated: several can land on the same day, and the rest would
    // otherwise queue up one dialog per app open.
    final progress = ref.read(serviceProgressProvider);
    final soldier = ref.read(activeSoldierProvider);
    if (progress != null && soldier != null) {
      final unlocked = ref
          .read(computeMilestonesProvider)
          .unlockedIds(progress);
      await ref
          .read(settingsControllerProvider.notifier)
          .markMilestonesUnlocked(soldier.id, unlocked);
    }

    // Marked whichever way the dialog was raised, so a milestone celebrated
    // as it happened is not shown again as the day's recap a few hours later.
    await _markRecapShown(milestone);

    if (!mounted) {
      _celebrating = false;
      return;
    }
    await showMilestoneCelebration(
      context,
      milestone,
      alreadyReached: alreadyReached,
    );
    _celebrating = false;
  }

  /// Offers Pro, once in a while, to someone who has just closed an ad. True
  /// when it did.
  Future<bool> _maybeOfferPro() async {
    if (_celebratedThisLaunch || _celebrating || !mounted) return false;
    final pro = ref.read(proProvider.notifier);
    if (!pro.shouldOffer) return false;
    // Nothing to offer while the store cannot sell it.
    if ((await pro.loadPlans()).isEmpty || !mounted) return false;
    pro.markOffered();
    await showProSheet(context);
    return true;
  }

  /// Asks for a store rating when [RateAppService] says it is time.
  Future<void> _maybeAskForRating() async {
    if (_celebratedThisLaunch || _celebrating || !mounted) return;
    final rating = ref.read(rateAppServiceProvider);
    if (!rating.shouldAsk) return;

    await rating.markAsked();
    if (!rating.usesOwnDialog) {
      await rating.requestSystemReview();
      return;
    }
    if (!mounted) return;
    final rate =
        await showDialog<bool>(
          context: context,
          builder: (context) => PostcardDialog(
            dove: true,
            title: AppStrings.rateTitle,
            body: AppStrings.rateBody,
            actions: [
              PostcardAction(
                label: AppStrings.rateNow,
                primary: true,
                onPressed: () => Navigator.of(context).pop(true),
              ),
              PostcardAction(
                label: AppStrings.rateLater,
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ],
          ),
        ) ??
        false;
    if (rate) await rating.rate();
  }

  /// Identifies one showing: this milestone, for this soldier, today.
  /// Null when there is no active soldier to attribute it to.
  String? _recapTag(Milestone milestone) {
    final soldier = ref.read(activeSoldierProvider);
    if (soldier == null) return null;
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}'
        '|${soldier.id}|${milestone.id}';
  }

  Future<void> _markRecapShown(Milestone milestone) async {
    final tag = _recapTag(milestone);
    if (tag == null) return;

    final prefs = ref.read(sharedPreferencesProvider);
    final today = tag.split('|').first;
    // Yesterday's entries are dropped on the way past, so the list stays the
    // size of one day's achievements rather than growing for the whole term.
    final kept = (prefs.getStringList(milestoneRecapShownKey) ?? const [])
        .where((e) => e.startsWith('$today|') && e != tag);
    await prefs.setStringList(milestoneRecapShownKey, [...kept, tag]);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<Milestone?>(pendingCelebrationProvider, (previous, next) {
      if (next != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _celebrate(next);
        });
      }
    });

    // Re-schedule notifications when the active soldier or notification
    // settings change. A soldier just added — or switched to — also brings
    // its own achievements, including one that may fall on today, so the
    // day's milestone is re-checked for the new profile.
    ref.listen(activeSoldierProvider, (_, _) {
      _syncBackground();
      _maybeShowTodaysMilestone();
    });
    ref.listen<({bool enabled, bool daily, int minutes, bool milestones})>(
      settingsControllerProvider.select(
        (s) => (
          enabled: s.notificationsEnabled,
          daily: s.dailyReminderEnabled,
          minutes: s.dailyReminderMinutes,
          milestones: s.milestoneNotificationsEnabled,
        ),
      ),
      (_, _) => _syncBackground(),
    );

    // A language switch brings new quotes; once they are in, the reminders
    // and the home widget are rewritten in the new language.
    ref.listen(quotesProvider, (previous, next) {
      if (next.hasValue && previous?.value != next.value) _syncBackground();
    });
    // Pushes come per language, so a switch moves the user to that topic.
    ref.listen(settingsControllerProvider.select((s) => s.language), (_, _) {
      unawaited(ref.read(pushServiceProvider).ensureSubscribed());
    });

    // Hide the navigation bar while the home screen is in immersive mode.
    final immersive = ref.watch(immersiveProvider);

    return Scaffold(
      // Let screen content flow behind the translucent glass nav bar.
      extendBody: true,
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: immersive
          ? null
          : GlassNavBar(
              currentIndex: _index,
              onTap: (i) => setState(() => _index = i),
              items: [
                GlassNavItem(
                  icon: Icons.home_outlined,
                  selectedIcon: Icons.home_rounded,
                  label: AppStrings.navHome,
                ),
                GlassNavItem(
                  icon: Icons.insights_outlined,
                  selectedIcon: Icons.insights_rounded,
                  label: AppStrings.navStats,
                ),
                GlassNavItem(
                  icon: Icons.auto_stories_outlined,
                  selectedIcon: Icons.auto_stories_rounded,
                  label: AppStrings.navDiary,
                ),
                GlassNavItem(
                  icon: Icons.settings_outlined,
                  selectedIcon: Icons.settings_rounded,
                  label: AppStrings.navSettings,
                ),
              ],
            ),
    );
  }
}
