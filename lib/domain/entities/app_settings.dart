import '../../core/l10n/app_language.dart';

/// How the app resolves light/dark appearance.
enum AppThemeMode {
  system('system'),
  light('light'),
  dark('dark');

  const AppThemeMode(this.id);
  final String id;

  /// Unknown or missing ids fall back to [dark], the app's default look.
  static AppThemeMode fromId(String? id) =>
      AppThemeMode.values.firstWhere((m) => m.id == id, orElse: () => dark);
}

/// Controls how much motion the UI uses, honoring the user's preference.
enum AnimationLevel {
  none('none'),
  reduced('reduced'),
  full('full');

  const AnimationLevel(this.id);
  final String id;

  static AnimationLevel fromId(String? id) =>
      AnimationLevel.values.firstWhere((l) => l.id == id, orElse: () => full);
}

/// User preferences. Pure domain entity.
///
/// [accentColorId] and [fontScaleId] are stable string ids resolved to concrete
/// values in the presentation layer, keeping the domain free of UI types.
class AppSettings {
  const AppSettings({
    this.themeMode = AppThemeMode.dark,
    this.language = AppLanguage.hy,
    this.accentColorId = 'apricot',
    this.fontScaleId = 'medium',
    this.animationLevel = AnimationLevel.full,
    this.backgroundImagePath,
    this.notificationsEnabled = false,
    // The notification of the day comes with notifications themselves: there
    // is no separate switch for it.
    this.dailyReminderEnabled = true,
    this.dailyReminderMinutes = 23 * 60, // 23:00, minutes since midnight
    this.milestoneNotificationsEnabled = true,
    this.unlockedMilestones = const <String, Set<String>>{},
  });

  final AppThemeMode themeMode;

  /// UI language. A fresh install starts from the phone's language (see
  /// main); after that it only changes when the user picks another.
  final AppLanguage language;
  final String accentColorId;
  final String fontScaleId;
  final AnimationLevel animationLevel;
  final String? backgroundImagePath;
  final bool notificationsEnabled;
  final bool dailyReminderEnabled;

  /// Daily reminder time expressed as minutes since midnight.
  final int dailyReminderMinutes;
  final bool milestoneNotificationsEnabled;

  /// Milestones already celebrated, keyed by soldier id.
  ///
  /// Per soldier rather than per app: two profiles run their own service and
  /// reach the same milestones on their own days, and one having celebrated
  /// something must not rob the other of it.
  final Map<String, Set<String>> unlockedMilestones;

  /// Key under which a set written before milestones were tracked per soldier
  /// is parked at load, until the controller can attribute it to whoever was
  /// active at the time. Not a soldier id — no profile can have this id.
  static const String legacyMilestonesKey = '_legacy';

  /// What has been celebrated for [soldierId]; empty for an unknown or
  /// missing profile.
  Set<String> milestonesOf(String? soldierId) => soldierId == null
      ? const <String>{}
      : (unlockedMilestones[soldierId] ?? const <String>{});

  static const AppSettings defaults = AppSettings();

  AppSettings copyWith({
    AppThemeMode? themeMode,
    AppLanguage? language,
    String? accentColorId,
    String? fontScaleId,
    AnimationLevel? animationLevel,
    String? backgroundImagePath,
    bool? notificationsEnabled,
    bool? dailyReminderEnabled,
    int? dailyReminderMinutes,
    bool? milestoneNotificationsEnabled,
    Map<String, Set<String>>? unlockedMilestones,
    bool clearBackgroundImage = false,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      language: language ?? this.language,
      accentColorId: accentColorId ?? this.accentColorId,
      fontScaleId: fontScaleId ?? this.fontScaleId,
      animationLevel: animationLevel ?? this.animationLevel,
      backgroundImagePath: clearBackgroundImage
          ? null
          : (backgroundImagePath ?? this.backgroundImagePath),
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      dailyReminderEnabled: dailyReminderEnabled ?? this.dailyReminderEnabled,
      dailyReminderMinutes: dailyReminderMinutes ?? this.dailyReminderMinutes,
      milestoneNotificationsEnabled:
          milestoneNotificationsEnabled ?? this.milestoneNotificationsEnabled,
      unlockedMilestones: unlockedMilestones ?? this.unlockedMilestones,
    );
  }
}
