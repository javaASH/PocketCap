import 'package:flutter_test/flutter_test.dart';
import 'package:pocketcap/budget/budget_engine.dart';
import 'package:pocketcap/budget/day_summary.dart';
import 'package:pocketcap/budget/plan.dart';
import 'package:pocketcap/budget/spend.dart';

DateTime d(int y, int m, int day) => DateTime.utc(y, m, day);

void main() {
  group('daySummary', () {
    test('under the cap: leftover goes to tomorrow', () {
      final r = daySummary(
        cap: 30000,
        spent: 22000,
        next: 38000,
        spread: 0,
        breakdown: {'coffee': 6000, 'commute': 16000},
        lifestyleLeft: 878000,
        lastDay: false,
      );
      expect(r.title, 'Nice! You spent ₹220 of ₹300');
      expect(r.body, contains('☕ ₹60 coffee · 🚕 ₹160 commute'));
      expect(r.body, contains('₹80 under your cap, added to tomorrow.'));
      expect(r.body, contains("Tomorrow's cap: ₹380"));
      expect(r.body, contains('Lifestyle left this period: ₹8,780'));
      expect(r.over, isFalse);
    });

    test('over the cap with floor and spread', () {
      final r = daySummary(
        cap: 18000,
        spent: 60000,
        next: 15000,
        spread: 27000,
        breakdown: {'shopping': 60000},
        lifestyleLeft: 828000,
        lastDay: false,
      );
      expect(r.title, 'You spent ₹600, ₹420 over your cap');
      expect(r.body, contains("Tomorrow's cap: ₹150"));
      expect(r.body, contains('₹270 more is spread over the rest of the period'));
      expect(r.over, isTrue);
    });

    test('nothing logged: nudges the user to add spends', () {
      final r = daySummary(cap: 30000, spent: 0, next: 60000, spread: 0, breakdown: const {}, lifestyleLeft: 900000, lastDay: false);
      expect(r.title, 'No spends logged today');
      expect(r.body, contains('Spent something? Add it in PocketCap'));
      expect(r.body, contains("Tomorrow's cap: ₹600"));
    });

    test('last day of the period: leftover moves to savings, no tomorrow cap', () {
      final r = daySummary(cap: 30000, spent: 10000, next: 0, spread: 0, breakdown: {'food': 10000}, lifestyleLeft: 120000, lastDay: true);
      expect(r.body, contains('Payday tomorrow. ₹1,200 lifestyle left moves to savings.'));
      expect(r.body, isNot(contains("Tomorrow's cap")));
    });
  });

  test('tonight() previews today from settings, state and today\'s spends', () {
    final settings = Settings(
      incomePaise: 3000000,
      percentages: presets[PlanKind.starter]!,
      fixedBillsPaise: 1200000,
      payDay: 1,
      dailyCategories: const {'coffee', 'commute'},
    );
    final st = startPeriod(settings, d(2026, 11, 1));
    final spends = [
      Spend(day: d(2026, 11, 1), amountPaise: 22000, category: 'coffee', createdAt: DateTime(2026, 11, 1, 9)),
      Spend(day: d(2026, 11, 1), amountPaise: 50000, category: 'groceries', createdAt: DateTime(2026, 11, 1, 10)),
    ];
    final r = tonight(settings, st, spends);
    expect(r.title, 'Nice! You spent ₹220 of ₹300'); // groceries is a monthly need, not daily
    expect(r.body, contains("Tomorrow's cap: ₹380"));
  });
}
