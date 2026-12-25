import '../entities/milestone.dart';
import '../entities/service_progress.dart';

/// Builds the milestone list for the current progress, flagging any that have
/// newly unlocked relative to the set already celebrated.
///
/// The list is sorted by the date each milestone falls on, so callers can show
/// it as a timeline and take the last unlocked entry as the furthest reached.
class ComputeMilestones {
  const ComputeMilestones();

  List<Milestone> call(
    ServiceProgress progress, {
    Set<String> alreadyUnlocked = const <String>{},
  }) {
    final milestones = <Milestone>[];

    for (final def in MilestoneCatalog.all) {
      if (!_applies(def, progress)) continue;
      final unlocked = _isUnlocked(def, progress);
      milestones.add(
        Milestone(
          id: def.id,
          kind: def.kind,
          value: def.value,
          unlocked: unlocked,
          estimatedDate: _dateOf(def, progress),
          justUnlocked: unlocked && !alreadyUnlocked.contains(def.id),
        ),
      );
    }
    for (final custom in progress.customMilestones) {
      final unlocked = _isCustomUnlocked(custom, progress);
      milestones.add(
        Milestone(
          id: custom.milestoneId,
          kind: MilestoneKind.custom,
          value: 0,
          title: custom.title,
          unlocked: unlocked,
          estimatedDate: _dayOf(custom.date),
          justUnlocked:
              unlocked && !alreadyUnlocked.contains(custom.milestoneId),
        ),
      );
    }

    // Ordered by calendar day rather than by instant, then by kind. Two
    // milestones that land on the same day are a near-certainty (half of a
    // two-year term is also "one year served"), and comparing timestamps
    // would order those on the minutes that a percentage happens to round to
    // — or on a daylight-saving shift. Dart's sort is not stable either, so
    // the tie is settled explicitly: days served, then days left, then the
    // percentage, then the user's own, which leaves the one they added
    // themselves last and makes it the one the celebration picks.
    milestones.sort((a, b) {
      final byDay = _dayOf(a.estimatedDate).compareTo(_dayOf(b.estimatedDate));
      return byDay != 0
          ? byDay
          : _tieRank(a.kind).compareTo(_tieRank(b.kind));
    });
    return List.unmodifiable(milestones);
  }

  /// The ids currently unlocked for the given progress.
  Set<String> unlockedIds(ServiceProgress progress) => {
        for (final def in MilestoneCatalog.all)
          if (_applies(def, progress) && _isUnlocked(def, progress))
            def.id,
        for (final custom in progress.customMilestones)
          if (_isCustomUnlocked(custom, progress)) custom.milestoneId,
      };

  static DateTime _dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

  static int _tieRank(MilestoneKind kind) => switch (kind) {
        MilestoneKind.daysServed || MilestoneKind.monthsServed => 0,
        MilestoneKind.daysRemaining => 1,
        MilestoneKind.percent => 2,
        MilestoneKind.custom => 3,
      };

  /// Opens at the start of its day. Not tied to the service having begun:
  /// the user picked the day, and it is theirs to put where they like.
  static bool _isCustomUnlocked(
    CustomMilestone custom,
    ServiceProgress progress,
  ) =>
      !progress.now.isBefore(_dayOf(custom.date));

  /// Whether a milestone can occur at all within this service.
  ///
  /// One that would fall on the discharge day is excluded along with any
  /// later: it would say the same thing as 100%.
  static bool _applies(MilestoneDefinition def, ServiceProgress progress) =>
      switch (def.kind) {
        MilestoneKind.percent => true,
        MilestoneKind.monthsServed => _dayOf(
          _dateOf(def, progress),
        ).isBefore(_dayOf(progress.end)),
        _ => def.value < progress.totalDays,
      };
  /// Reached once its date has come. One rule for every kind, so a card
  /// never shows as opened on a day still ahead, and the notification and
  /// the day's celebration land on the day it actually opened. Guarded on
  /// hasStarted so a profile whose service is still in the future does not
  /// count its full term as "few days left".
  static bool _isUnlocked(MilestoneDefinition def, ServiceProgress progress) =>
      progress.hasStarted && !progress.now.isBefore(_dateOf(def, progress));

  static DateTime _dateOf(MilestoneDefinition def, ServiceProgress progress) =>
      switch (def.kind) {
        MilestoneKind.percent => progress.start.add(
            Duration(
              seconds: (progress.end.difference(progress.start).inSeconds *
                      def.value /
                      100)
                  .round(),
            ),
          ),
        MilestoneKind.daysServed =>
          progress.start.add(Duration(days: def.value)),
        MilestoneKind.monthsServed => _addMonths(progress.start, def.value),
        // The day the countdown first reads [value]: it rounds down, so
        // "100 days left" shows from the moment less than 101 remain.
        MilestoneKind.daysRemaining =>
          progress.end.subtract(Duration(days: def.value + 1)),
        // The catalogue holds none: the user's own carry their date
        // themselves and never come through here.
        MilestoneKind.custom =>
          throw ArgumentError.value(def.id, 'def', 'not a catalogue kind'),
      };

  /// [months] calendar months after [from], on the same day of the month at
  /// the same time. A day the target month doesn't have falls back to its
  /// last day: a month after 31 January is 28 (or 29) February.
  static DateTime _addMonths(DateTime from, int months) {
    final firstOfTarget = DateTime(from.year, from.month + months);
    final lastDay =
        DateTime(firstOfTarget.year, firstOfTarget.month + 1, 0).day;
    return DateTime(
      firstOfTarget.year,
      firstOfTarget.month,
      from.day > lastDay ? lastDay : from.day,
      from.hour,
      from.minute,
      from.second,
      from.millisecond,
      from.microsecond,
    );
  }
}
