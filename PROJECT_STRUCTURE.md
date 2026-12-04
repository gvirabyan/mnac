# PROJECT_STRUCTURE.md — navigation map for «Դեպի Տուն» (depitun)

> Read this first every task to locate files fast. Keep it updated when files are added/moved.
> Conventions: **UI text Armenian (only via `core/l10n/app_strings.dart`)**, **code/comments English**.
> Stack: Flutter 3.38 / Dart 3.10 · Clean Architecture · Riverpod 3.x (`.value`, NOT `.valueOrNull`) · storage = shared_preferences (local) + read-only Firestore `announcements` (push history).

---

## Quick "where do I change X?"

| Task | File(s) |
|------|---------|
| Add/edit any UI text | `lib/core/l10n/app_strings.dart` (single source) |
| Colors / palette / accents | `lib/core/theme/app_colors.dart`, `accent_palette.dart` |
| Fonts / text sizes | `lib/core/theme/app_typography.dart` |
| Light/dark ThemeData | `lib/core/theme/app_theme.dart` |
| Spacing / radius / durations | `lib/core/constants/app_sizes.dart`, `app_durations.dart` |
| Service length / milestone thresholds | `lib/core/constants/service_constants.dart` |
| User's own achievements (title + date) | `presentation/milestones/custom_milestone_editor.dart`, `CustomMilestone` in `domain/entities/milestone.dart` |
| Countdown / progress math | `lib/domain/usecases/compute_service_progress.dart`, `compute_milestones.dart` |
| Storage keys / persistence | `lib/data/datasources/local_prefs_data_source.dart` |
| Wire a new repo/usecase/service (DI) | `lib/core/di/providers.dart` |
| Add a dependency provider override at startup | `lib/main.dart` |
| Home countdown UI / hero background | `lib/presentation/home/` |
| Multi-soldier list/switch/add/edit/delete | `lib/presentation/soldiers/soldier_switcher_sheet.dart`, `soldier_form/` |
| Notifications logic | `lib/services/notification_service.dart` (synced from `shell/main_shell.dart`) |
| Settings screen sections | `lib/presentation/settings/settings_screen.dart` |
| Share-as-image card (design / flow) | `lib/presentation/share/` (`share_card.dart` visuals, `share_card_screen.dart` preview+share), capture util `lib/services/widget_to_image.dart` |
| Bottom-nav / app-wide listeners (celebration, notif sync) | `lib/presentation/shell/main_shell.dart` |
| Scheduled broadcast pushes + push history (server) | `functions/index.js`, `firestore.rules`, `firestore.indexes.json`, topic in `functions/.env` |
| Diary (entries, photos, photo limits) | `lib/presentation/diary/`, limits in `domain/entities/diary_entry.dart`, rewarded ad units in `services/rewarded_ad_service.dart` |
| Push history (app side) | screen `presentation/announcements/announcements_screen.dart`, bell `_AnnouncementsButton` in `home_screen.dart`, state `presentation/shared/state/announcements_provider.dart` |

---

## Key providers (Riverpod)

- **DI / composition root** — `core/di/providers.dart`
  - `sharedPreferencesProvider` (overridden in main), `localPrefsDataSourceProvider`
  - `soldiersRepositoryProvider`, `settingsRepositoryProvider`, `backupRepositoryProvider`
  - `initialSoldiersProvider`, `initialActiveIdProvider`, `initialSettingsProvider` (overridden in main)
  - `computeServiceProgressProvider`, `computeMilestonesProvider`, `backupDataProvider`, `restoreDataProvider`
- **State** — `presentation/shared/state/`
  - `soldiersControllerProvider` (`SoldiersController`, list + activeId) + **`activeSoldierProvider`** ← screens read this for the current soldier
  - `settingsControllerProvider` (`SettingsController`)
  - `immersiveProvider` (bool) — home long-press hides UI + navbar (MainShell watches it)
  - theme: `lightThemeProvider`, `darkThemeProvider`, `themeModeProvider`, `accentColorProvider`, `fontScaleProvider`
- **Home** — `presentation/home/home_controller.dart`
  - `clockProvider` (1s ticker), **`serviceProgressProvider`** (live ServiceProgress for active soldier), `quotesProvider` (FutureProvider<List<String>>)
  - `epochDayProvider` (day ordinal, re-emits at local midnight), **`quoteOfTheDayProvider`** (deterministic quote-of-the-day; advances at 00:00) — used by `QuoteBanner`
- **Milestones** — `presentation/milestones/milestones_controller.dart`
  - `milestonesProvider` (list), `pendingCelebrationProvider` (int? threshold to celebrate)
- **Push history** — `announcementsRepositoryProvider` (DI) → `announcementsProvider` (autoDispose, up to 50 docs, unfiltered — history screen only, filter via `gate.visible`), **`announcementGateProvider`** (`AnnouncementGate`: hides a fresh announcement until its push is seen on this device — arrived in the open app / tapped (`PushService` via `pushArrivalsProvider`) / found in the system tray (checked at launch + every resume); backstop `announcementPushGrace` = 10 min after send; watches 1 doc), `announcementsSeenProvider` (prefs `announcements_seen_v1`), `hasUnreadAnnouncementsProvider` (bell dot)
- **Services** — `notificationServiceProvider` (overridden in main with initialized instance), `imageStorageServiceProvider`

---

## File tree (with purpose)

```
lib/
├── main.dart                     # bootstrap: prefs, load soldiers/settings, init NotificationService, ProviderScope overrides
├── app/
│   ├── app.dart                  # MaterialApp, Armenian locale, theme wiring, home: RootGate
│   └── router/app_router.dart    # RootGate (splash → MainShell; fresh install: language picker first) + appPageRoute() transition
├── core/
│   ├── constants/                # app_sizes, app_durations, service_constants
│   ├── l10n/app_strings.dart     # ALL Armenian UI strings + helpers (daysLeftBody, milestoneTitle/Message)
│   ├── theme/                    # app_colors, accent_palette, app_gradients, app_typography (FontScale), app_theme
│   ├── utils/                    # date_utils (AppDateUtils, Armenian months), duration_breakdown, result
│   └── di/providers.dart         # composition root (see providers above)
├── domain/                       # pure Dart, no Flutter
│   ├── entities/                 # soldier_profile, app_settings (AppThemeMode/AnimationLevel enums), service_progress, milestone
│   ├── repositories/             # soldiers_repository, settings_repository, backup_repository (interfaces)
│   └── usecases/                 # compute_service_progress, compute_milestones, backup_data, restore_data
├── data/
│   ├── datasources/local_prefs_data_source.dart  # keys: soldiers_v1, active_soldier_v1, settings_v1, announcements_seen_v1, announcements_v1 (push history saved from Firestore + per-language 'since' send time, so opening history fetches only newer docs), profile_v1(legacy)
│   ├── models/                   # soldier_profile_model, app_settings_model (JSON <-> entity)
│   └── repositories/             # soldiers_repository_impl (migrates legacy profile), settings_repository_impl, backup_repository_impl
├── presentation/
│   ├── language/language_picker_dialog.dart  # first-launch language picker (flag + name in itself); shown while languageChoicePendingProvider (fresh install)
│   ├── shell/
│   │   ├── main_shell.dart        # 4 tabs (extendBody) + app-wide listeners: milestone celebration + notif/widget sync (lifecycle); hides nav in immersive
│   │   └── glass_nav_bar.dart     # custom glassmorphic floating bottom nav (blur + gradient, selected = accent pill w/ label)
│   ├── home/
│   │   ├── home_screen.dart      # empty-state OR countdown; greeting->switcher; bg = ACTIVE SOLDIER's photo (same source as avatar); wallpaper btn sets that photo; long-press => immersive (hide UI+navbar)
│   │   ├── home_controller.dart  # clock/serviceProgress/quotes providers
│   │   └── widgets/              # circular_countdown (CustomPainter), unit_breakdown_row, discharge_date_chip, quote_banner, home_background (painted Ararat / custom image)
│   ├── announcements/announcements_screen.dart  # push history list (newest first, dot on ones new this visit); opened from the 🔔 in home's top row, which shows a dot when something unseen exists
│   ├── cartoon/cartoon_screen.dart  # AI cartoon of a photo (default: active soldier's): before/after, set as photo, share; SWITCHED OFF for now: its ✨ entry button in home_screen.dart is commented out (see note there)
│   ├── splash/                 # splash_screen + widgets/flying_logo (dove flies in with near+far wing, lands, light sweep + halo; layers assets/icon/dove_*.png baked by tool/split_logo_wing.py — no runtime blur)
│   ├── share/                  # share_card (fixed-size shareable card visuals) + share_card_screen (preview + system share); reached from home top-row share button
│   ├── soldiers/soldier_switcher_sheet.dart  # bottom sheet: list/switch/edit/delete + add; showSoldierSwitcher()
│   ├── soldier_form/
│   │   ├── soldier_form_screen.dart          # create/edit: photo + required name + start date + end date (auto-fills +18mo on start pick); no unit/presets
│   │   └── widgets/photo_picker_tile.dart
│   ├── statistics/               # statistics_screen + widgets/ (stat_tile, served_remaining_bar)
│   ├── milestones/               # milestones_screen (add-own card heads the list), milestones_controller, milestone_celebration (confetti+haptics), custom_milestone_editor (bottom sheet: add/edit/delete user's own: title + date, stored on SoldierProfile.customMilestones, carried into ServiceProgress so list/calendar/notifs/celebration include them), milestone_text (displayTitle/displayMessage), widgets/milestone_card
│   ├── calendar/                 # calendar_screen (opened from the diary's app bar) + widgets/ (service_calendar grid, calendar_legend)
│   ├── diary/                    # diary tab: diary_screen (list), diary_editor_screen (autosaves; 1 photo free, 3 more per entry for a rewarded ad, 10 with Pro), diary_photo_screen; state in shared/state/diary_controller.dart; stored by data/repositories/diary_repository_impl.dart in <documents>/diary (photos excluded from Android cloud backup)
│   ├── pro/pro_sheet.dart        # bottom sheet that sells/restores Pro; opened from settings, the diary's photo limit, and at most weekly after the launch ad
│   ├── settings/
│   │   ├── settings_screen.dart  # APP-LEVEL only: personalization, _NotificationsGroup, backup/restore/reset, about/feedback (no per-soldier items — soldiers managed from home switcher)
│   │   ├── personalization_screen.dart  # app-level: theme/accent/font/animation only (photo+background are per-soldier, set in soldier form / home)
│   │   ├── about_screen.dart     # about + privacy + version
│   │   └── widgets/              # settings_tile, accent_picker, option_segments
│   └── shared/
│       ├── state/                # soldiers_controller, settings_controller, theme_providers
│       └── widgets/              # gradient_scaffold, glass_card, primary_button, section_header, app_loading, empty_state, animated_counter
└── services/
    ├── push_service.dart         # FCM: everyone subscribed to topic `all`; foreground pushes re-shown locally
    ├── notification_service.dart # flutter_local_notifications 22 + timezone; daily inactivity reminder (19:00) + milestones; sync() best-effort
    ├── home_widget_service.dart  # writes countdown to Android home-screen widget via home_widget; sync() from MainShell._syncBackground
    ├── image_storage_service.dart # copy picked images into app docs dir
    ├── cartoon_avatar_service.dart # OpenAI image edit: photo -> cartoon soldier portrait (key in git-ignored core/config/secrets.dart; Codemagic writes it from OPENAI_API_KEY)
    ├── pro_service.dart          # proProvider: Pro owned or not (one-time purchase `mnac_pro`, StoreKit); iOS only for now, see proAvailable
    ├── rewarded_ad_service.dart  # opt-in ad for a reward (extra diary photos); no ad available = reward given anyway
    └── widget_to_image.dart      # captureBoundaryToPng(): RepaintBoundary -> PNG in temp dir (for share card)

functions/index.js   # Cloud Function, every 5 min: announcements with status "scheduled" & sendAt<=now -> FCM topic (PUSH_TOPIC in functions/.env) -> status "sent"; >6h late -> "expired". Optional `audience: "hy"|"ru"|"en"` sends to that language's topic only and ends as status "sent_<lang>", listed only by that language
firestore.rules      # clients may read announcements only where status is 'sent' or 'sent_<lang>'; no client writes

android/app/src/main/kotlin/com/virabyan/mnac/DepitunWidgetProvider.kt  # native widget (RemoteViews) + tap-to-open  (app id: com.virabyan.mnac)
android/app/src/main/res/{layout/depitun_widget.xml, xml/depitun_widget_info.xml, drawable/widget_background.xml}

test/
├── app_smoke_test.dart           # boots into home empty-state (no soldier)
├── domain/                       # compute_service_progress, compute_milestones
├── data/serialization_test.dart  # JSON round-trips
└── presentation/                 # home_screen, milestones (pendingCelebration), soldiers_controller
```

Tests override: `sharedPreferencesProvider`, `initialSoldiersProvider`, `initialActiveIdProvider`, `initialSettingsProvider` (and `GoogleFonts.config.allowRuntimeFetching = false` for widget tests).

---

## Native config
- `android/app/build.gradle.kts` — core library desugaring enabled (`desugar_jdk_libs:2.1.4`) for notifications.
- `android/app/src/main/AndroidManifest.xml` — POST_NOTIFICATIONS / RECEIVE_BOOT_COMPLETED / VIBRATE perms + flutter_local_notifications boot receivers.

## Status / roadmap
See `PROJECT_PLAN.md` for the phase checklist. Done: Phases 0–10 + 12, plus onboarding-removal, multi-soldier, Armenian app name. **Skipped: Phase 11** (Android home-screen widgets — user choice). Phase 12.4 partial: app name set; launcher-icon art + native splash need real image assets.

`shared/animations/fade_slide_in.dart` = entrance polish (FadeSlideIn, gated to AnimationLevel.full). Home isolates the 1s rebuild to `_CountdownHero`/`_BreakdownCard` (RepaintBoundary); Calendar/Stats avoid per-second rebuilds.
```
