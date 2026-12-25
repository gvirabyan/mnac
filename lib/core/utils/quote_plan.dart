import 'package:shared_preferences/shared_preferences.dart';

import 'daily_quote.dart';
import 'quote_bag.dart';

/// Which quote is the word of each day, decided ahead and kept.
///
/// Home shows the day's word and the 23:00 notification carries it, and the
/// notifications are scheduled a month ahead, so a day's word has to be known
/// before the day comes. Each day is given its quote the first time anyone
/// asks, drawn at random from [QuoteBag] (so no quote comes back until all
/// have been shown), and the pick is saved: asking again, from Home or from
/// the next reschedule, gives the same quote. Days that have passed are
/// forgotten.
///
/// Quotes are kept by their position in the list, which is the same in every
/// language, so a language switch changes the wording but not the pick.
class QuotePlan {
  QuotePlan(this._prefs);

  final SharedPreferences _prefs;

  static const _planKey = 'quote_plan';
  static const _bagKey = 'home_quote_shown';

  // Where Home kept the day's pick before the plan, so the word already on
  // screen today doesn't change on the update.
  static const _legacyDayKey = 'home_quote_day';
  static const _legacyIndexKey = 'home_quote_index';

  /// The word of [date]'s day among [quotes]; null when there are none.
  String? quoteFor(List<String> quotes, DateTime date) {
    if (quotes.isEmpty) return null;
    return quotes[indexFor(DailyQuote.dayOrdinal(date), quotes.length)];
  }

  /// The position of the word of [day] (a [DailyQuote.dayOrdinal]) among
  /// [count] quotes, picking and saving it if the day has none yet.
  int indexFor(int day, int count) {
    assert(count > 0);
    final plan = _load();
    final planned = plan[day];
    if (planned != null && planned < count) return planned;

    final today = DailyQuote.dayOrdinal(DateTime.now());
    final legacyIndex = _prefs.getInt(_legacyIndexKey);
    int pick;
    if (day == today &&
        _prefs.getInt(_legacyDayKey) == today &&
        legacyIndex != null &&
        legacyIndex < count) {
      pick = legacyIndex;
    } else {
      // Never the same as the day before, even across a refill of the bag.
      final before = plan[day - 1];
      pick = QuoteBag(_prefs, _bagKey).next(count, avoid: before);
    }

    plan[day] = pick;
    plan.removeWhere((d, _) => d < today);
    _prefs.setStringList(_planKey, [
      for (final e in plan.entries) '${e.key}:${e.value}',
    ]);
    return pick;
  }

  Map<int, int> _load() => {
    for (final s in _prefs.getStringList(_planKey) ?? const <String>[])
      if (s.split(':') case [final d, final i]
          when int.tryParse(d) != null && int.tryParse(i) != null)
        int.parse(d): int.parse(i),
  };
}
