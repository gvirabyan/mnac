import 'dart:ui';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'core/di/providers.dart';
import 'core/l10n/app_language.dart';
import 'core/l10n/app_strings.dart';
import 'core/utils/app_files.dart';
import 'data/datasources/local_prefs_data_source.dart';
import 'data/repositories/settings_repository_impl.dart';
import 'data/repositories/soldiers_repository_impl.dart';
import 'domain/entities/app_settings.dart';
import 'firebase_options.dart';
import 'presentation/home/home_controller.dart';
import 'presentation/shared/state/announcements_provider.dart';
import 'presentation/splash/splash_screen.dart';
import 'services/interstitial_ad_service.dart';
import 'services/notification_service.dart';
import 'services/push_service.dart';

/// Set once everyone already on the app has been moved onto the dark theme.
const String _darkThemeAppliedKey = 'dark_theme_default_applied';

/// Set once everyone already on the app has had the notification of the day
/// switched on and moved to 23:00.
const String _dailyAt23AppliedKey = 'daily_reminder_23_applied';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // The app's fonts ship in assets/google_fonts (the very files google_fonts
  // would otherwise download on first launch), so text shows in its own face
  // from the first frame, offline too. Their licence goes on the licences
  // page with the rest.
  LicenseRegistry.addLicense(() async* {
    final ofl = await rootBundle.loadString('assets/google_fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(['google_fonts'], ofl);
  });
  // The splash goes up on the very first frame, before anything is loaded,
  // so the OS launch screen only lasts as long as Flutter itself takes to
  // start; everything below is prepared while the dove flies.
  runApp(const _Boot());
}

/// Shows the splash at once and, meanwhile, prepares the app ([_prepare]).
/// The app takes over, crossfading in as the splash used to hand over to
/// the home screen, once both the splash has played out and the app is
/// ready; if preparing takes longer than the splash, its last frame waits.
class _Boot extends StatefulWidget {
  const _Boot();

  @override
  State<_Boot> createState() => _BootState();
}

class _BootState extends State<_Boot> {
  Widget? _app;
  bool _splashDone = false;

  @override
  void initState() {
    super.initState();
    // A failure here is reported like any uncaught error; the splash then
    // stays on its last frame, as the app could not start without this.
    _prepare().then((app) {
      if (mounted) setState(() => _app = app);
    });
  }

  @override
  Widget build(BuildContext context) {
    final ready = _app != null && _splashDone;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      child: ready
          ? KeyedSubtree(key: const ValueKey('app'), child: _app!)
          : MaterialApp(
              key: const ValueKey('splash'),
              debugShowCheckedModeBanner: false,
              theme: ThemeData(brightness: Brightness.dark),
              home: SplashScreen(
                onFinished: () => setState(() => _splashDone = true),
              ),
            ),
    );
  }
}

/// Everything the app needs before its first real frame: Firebase, local
/// storage, settings, soldiers, notifications and the day's quotes. Returns
/// the app, wired up with all of it.
///
/// Steps that don't need each other run side by side, so the splash waits
/// for the slowest of them rather than for all of them in a row: Firebase,
/// local storage and the documents folder first; then, once the settings
/// have given the language, the notifications (whose channel is named in
/// it), the soldiers and the quotes.
Future<Widget> _prepare() async {
  // Initialize local storage and preload data so the first frame is correct.
  final (_, prefs, _) = await (
    Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform),
    SharedPreferences.getInstance(),
    AppFiles.init(),
  ).wait;
  final dataSource = LocalPrefsDataSource(prefs);
  final settingsRepo = SettingsRepositoryImpl(dataSource);
  // Nothing saved yet means a fresh install, which follows the phone's
  // language rather than the Armenian default of [AppSettings] — preselected
  // in the language picker shown after the splash.
  final isFreshInstall = dataSource.readSettingsJson() == null;
  var settings = await settingsRepo.load();
  if (isFreshInstall) {
    settings = settings.copyWith(
      language: AppLanguage.fromLocales(PlatformDispatcher.instance.locales),
    );
  }
  // Dark became the default look, and everyone who already had the
  // app is moved onto it once, whatever they had picked before; any choice
  // made after that sticks. A fresh install already starts dark, and is not
  // saved here so as not to pass for a returning user before the language
  // has been chosen.
  if (!(prefs.getBool(_darkThemeAppliedKey) ?? false)) {
    if (!isFreshInstall && settings.themeMode != AppThemeMode.dark) {
      settings = settings.copyWith(themeMode: AppThemeMode.dark);
      await settingsRepo.save(settings);
    }
    await prefs.setBool(_darkThemeAppliedKey, true);
  }
  // The notification of the day used to be off for almost everyone: allowing
  // notifications on the first launch switched on notifications but not it,
  // and there is no switch of its own to turn it on. It now comes every day
  // at 23:00, so it is switched on and moved there once for everyone who
  // already had the app. It still needs notifications to be allowed. The app
  // offers no choice of time, so no one's own time is overwritten.
  if (!(prefs.getBool(_dailyAt23AppliedKey) ?? false)) {
    if (!isFreshInstall &&
        (!settings.dailyReminderEnabled ||
            settings.dailyReminderMinutes != 23 * 60)) {
      settings = settings.copyWith(
        dailyReminderEnabled: true,
        dailyReminderMinutes: 23 * 60,
      );
      await settingsRepo.save(settings);
    }
    await prefs.setBool(_dailyAt23AppliedKey, true);
  }
  AppStrings.language = settings.language;

  final soldiersRepo = SoldiersRepositoryImpl(dataSource);
  final notifications = NotificationService();
  // Preload motivational quotes so the home quote shows on the very first frame
  // (returning a non-Future from overrideWith makes the value available
  // synchronously, avoiding an empty banner right after adding a soldier).
  // Guarded so a malformed asset degrades to lazy loading instead of crashing.
  Future<List<String>?> preloadQuotes() async {
    try {
      return await loadQuotes(settings.language);
    } catch (_) {
      return null;
    }
  }

  final (soldiers, activeId, _, quotes) = await (
    soldiersRepo.loadAll(),
    soldiersRepo.loadActiveId(),
    notifications.init(),
    preloadQuotes(),
  ).wait;

  // Broadcast pushes. Only the listener here — joining the topic raises the
  // notification prompt on iOS, which belongs with the rest of the startup
  // prompts, after the splash. See `runStartupSequence`.
  final push = PushService(notifications);
  push.init();

  // Neither the consent prompts nor the ad SDK they gate are touched here:
  // anything shown while this runs would land on top of the splash. They
  // run from RootGate once the splash is done.
  final interstitialAds =
      InterstitialAdService(prefs, isFreshInstall: isFreshInstall);

  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      initialSettingsProvider.overrideWithValue(settings),
      languageChoicePendingProvider.overrideWithValue(isFreshInstall),
      initialSoldiersProvider.overrideWithValue(soldiers),
      initialActiveIdProvider.overrideWithValue(activeId),
      notificationServiceProvider.overrideWithValue(notifications),
      pushServiceProvider.overrideWithValue(push),
      pushArrivalsProvider.overrideWithValue(push),
      interstitialAdServiceProvider.overrideWithValue(interstitialAds),
      if (quotes != null)
        preloadedQuotesProvider.overrideWithValue(
          (language: settings.language, quotes: quotes),
        ),
    ],
    child: const DepiTunApp(),
  );
}
