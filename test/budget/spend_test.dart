import 'package:flutter_test/flutter_test.dart';
import 'package:pocketcap/budget/spend.dart';

Spend s(int paise, String cat) =>
    Spend(day: DateTime.utc(2026, 11, 1), amountPaise: paise, category: cat, createdAt: DateTime(2026, 11, 1, 9));

void main() {
  const daily = {'coffee', 'commute'};
  final spends = [s(18000, 'coffee'), s(24000, 'commute'), s(50000, 'groceries'), s(6000, 'coffee')];

  test('daily total counts only daily-cap categories', () {
    expect(dailySpent(spends, daily), 48000);
  });
  test('needs total counts everything else', () {
    expect(needsSpent(spends, daily), 50000);
  });
  test('breakdown groups daily spends by category, in first-spent order', () {
    expect(dailyBreakdown(spends, daily), {'coffee': 24000, 'commute': 24000});
    expect(dailyBreakdown(spends, daily).keys.first, 'coffee');
  });
  test('empty list is zero', () {
    expect(dailySpent(const [], daily), 0);
    expect(dailyBreakdown(const [], daily), isEmpty);
  });
}
