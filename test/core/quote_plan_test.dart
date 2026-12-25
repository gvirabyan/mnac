import 'package:depitun/core/utils/daily_quote.dart';
import 'package:depitun/core/utils/quote_plan.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late SharedPreferences prefs;
  final today = DailyQuote.dayOrdinal(DateTime.now());

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  test('a day keeps its quote, asked again or by a new plan', () {
    final first = QuotePlan(prefs).indexFor(today + 3, 10);
    expect(QuotePlan(prefs).indexFor(today + 3, 10), first);
    expect(QuotePlan(prefs).indexFor(today + 3, 10), first);
  });

  test('no quote comes back before every one has been a day\'s word', () {
    final plan = QuotePlan(prefs);
    final picks = [for (var d = 0; d < 10; d++) plan.indexFor(today + d, 10)];
    expect(picks.toSet(), hasLength(10));
  });

  test('two days in a row never share a quote, across a refill', () {
    final plan = QuotePlan(prefs);
    for (var d = 1; d < 40; d++) {
      expect(
        plan.indexFor(today + d, 3),
        isNot(plan.indexFor(today + d - 1, 3)),
      );
    }
  });

  test("today's word from before the update stays today's word", () async {
    SharedPreferences.setMockInitialValues({
      'home_quote_day': today,
      'home_quote_index': 7,
    });
    prefs = await SharedPreferences.getInstance();
    expect(QuotePlan(prefs).indexFor(today, 10), 7);
  });

  test('passed days are forgotten', () {
    final plan = QuotePlan(prefs);
    plan.indexFor(today, 10);
    plan.indexFor(today + 1, 10);
    expect(
      prefs.getStringList('quote_plan')!.every(
        (e) => int.parse(e.split(':').first) >= today,
      ),
      isTrue,
    );
  });
}
