import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

/// Draws quotes at random without repeats: each pick comes from the ones not
/// shown yet, and only once every quote has been shown does the bag refill.
/// The shown set is saved under [key], so it survives app restarts.
///
/// Quotes are tracked by their position in the list, which is the same in
/// every language, so switching language doesn't reset the bag. Positions
/// past the end of a shorter list are ignored; quotes added later simply
/// join the ones still to come.
class QuoteBag {
  QuoteBag(this._prefs, this.key);

  final SharedPreferences _prefs;
  final String key;
  static final _random = Random();

  /// The next quote's position among [count] quotes. After a refill it is
  /// never [avoid], so the last quote of one round can't open the next.
  int next(int count, {int? avoid}) {
    assert(count > 0);
    final shown = <int>{
      for (final s in _prefs.getStringList(key) ?? const <String>[])
        if (int.tryParse(s) case final i? when i >= 0 && i < count) i,
    };
    var left = [
      for (var i = 0; i < count; i++)
        if (!shown.contains(i)) i,
    ];
    if (left.isEmpty) {
      shown.clear();
      left = [
        for (var i = 0; i < count; i++)
          if (i != avoid || count == 1) i,
      ];
    }
    final pick = left[_random.nextInt(left.length)];
    shown.add(pick);
    _prefs.setStringList(key, [for (final i in shown) '$i']);
    return pick;
  }
}
