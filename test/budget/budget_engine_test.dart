import 'package:flutter_test/flutter_test.dart';
import 'package:pocketcap/budget/budget_engine.dart';
import 'package:pocketcap/budget/plan.dart';

DateTime d(int y, int m, int day) => DateTime.utc(y, m, day);

// ₹30,000, Starter, paid on the 1st: lifestyle ₹9,000. November has 30 days.
final settings = Settings(
  incomePaise: 3000000,
  percentages: presets[PlanKind.starter]!,
  fixedBillsPaise: 1200000,
  payDay: 1,
  dailyCategories: const {'coffee', 'food', 'commute'},
);

void main() {
  test('starting on payday: base is lifestyle ÷ days in the period', () {
    final s = startPeriod(settings, d(2026, 11, 1));
    expect(s.base, 30000); // ₹300
    expect(s.cap, 30000);
    expect(s.day, d(2026, 11, 1));
  });

  test('starting mid-period spreads lifestyle over the days left', () {
    final s = startPeriod(settings, d(2026, 11, 7)); // 24 days left incl. today
    expect(s.base, 900000 ~/ 24); // ₹375
  });

  test('same day: nothing to close', () {
    final s = startPeriod(settings, d(2026, 11, 1));
    final r = advanceTo(settings, s, d(2026, 11, 1), (_) => 0);
    expect(r.closed, isEmpty);
    expect(r.state.cap, 30000);
  });

  test('catches up several missed days in order, matching the prototype example', () {
    final spends = {d(2026, 11, 1): 22000, d(2026, 11, 2): 50000};
    final s = startPeriod(settings, d(2026, 11, 1));
    final r = advanceTo(settings, s, d(2026, 11, 3), (day) => spends[day] ?? 0);
    expect(r.closed.map((c) => c.next), [38000, 18000]);
    expect(r.state.day, d(2026, 11, 3));
    expect(r.state.cap, 18000);
    expect(r.state.lifeSpent, 72000);
  });

  test('closing is idempotent: advancing to the same day twice changes nothing', () {
    final s = startPeriod(settings, d(2026, 11, 1));
    final a = advanceTo(settings, s, d(2026, 11, 3), (_) => 0).state;
    final b = advanceTo(settings, a, d(2026, 11, 3), (_) => 0);
    expect(b.closed, isEmpty);
    expect(b.state.cap, a.cap);
  });

  test('payday starts a new period and moves lifestyle leftover to savings', () {
    final s = startPeriod(settings, d(2026, 11, 29));
    // 29 Nov: 2 days left -> base ₹4,500. Spend ₹1,000 on the 29th and ₹500 on the 30th.
    final spends = {d(2026, 11, 29): 100000, d(2026, 11, 30): 50000};
    final r = advanceTo(settings, s, d(2026, 12, 1), (day) => spends[day] ?? 0);
    expect(r.periodsEnded, hasLength(1));
    expect(r.periodsEnded.single.leftoverToSavings, 900000 - 150000);
    expect(r.state.day, d(2026, 12, 1));
    expect(r.state.base, 900000 ~/ 31); // December has 31 days
    expect(r.state.lifeSpent, 0);
  });

  test('overspent period sends nothing to savings', () {
    final s = startPeriod(settings, d(2026, 11, 30));
    final r = advanceTo(settings, s, d(2026, 12, 1), (_) => 1000000);
    expect(r.periodsEnded.single.leftoverToSavings, 0);
  });

  test('changing income mid-period rebases from what is left', () {
    final s = startPeriod(settings, d(2026, 11, 1));
    final mid = advanceTo(settings, s, d(2026, 11, 11), (_) => 30000).state; // spent ₹300 x 10 days
    final raised = settings.copyWith(incomePaise: 4000000); // lifestyle now ₹12,000
    final r = rebase(raised, mid);
    // ₹12,000 - ₹3,000 spent = ₹9,000 over 20 days left = ₹450
    expect(r.base, 45000);
    expect(r.cap, 45000);
    expect(r.lifeSpent, 300000);
  });

  test('changing pay day rebases onto the new period', () {
    final s = startPeriod(settings, d(2026, 11, 10));
    final moved = settings.copyWith(payDay: 15);
    final r = rebase(moved, s);
    expect(r.periodStart, d(2026, 10, 15));
  });
}
