import 'package:flutter_test/flutter_test.dart';
import 'package:pocketcap/budget/rollover.dart';

// Amounts in paise. The first five cases are the prototype's worked example (₹300 base).
void main() {
  test('underspend carries to tomorrow', () {
    final r = closeDay(base: 30000, cap: 30000, spent: 22000, remaining: 900000, daysLeft: 23);
    expect(r.next, 38000);
    expect(r.base, 30000);
    expect(r.spread, 0);
  });

  test('overspend reduces tomorrow', () {
    final r = closeDay(base: 30000, cap: 38000, spent: 50000, remaining: 900000, daysLeft: 22);
    expect(r.next, 18000);
  });

  test('tomorrow never drops below 50% of base; the rest is spread over the remaining days', () {
    final r = closeDay(base: 30000, cap: 18000, spent: 60000, remaining: 900000, daysLeft: 21);
    expect(r.next, 15000);
    expect(r.spread, 27000);
    expect(r.base, 30000 - 27000 ~/ 20); // spread over the 20 days after tomorrow
  });

  test('cap never exceeds the lifestyle money left', () {
    final r = closeDay(base: 30000, cap: 30000, spent: 0, remaining: 10000, daysLeft: 10);
    expect(r.next, 10000);
  });

  test('period over: no cap tomorrow', () {
    final r = closeDay(base: 30000, cap: 30000, spent: 10000, remaining: 900000, daysLeft: 0);
    expect(r.next, 0);
  });

  test('overspend with only tomorrow left: floor still applies, base unchanged', () {
    final r = closeDay(base: 30000, cap: 30000, spent: 80000, remaining: 900000, daysLeft: 1);
    expect(r.next, 15000);
    expect(r.base, 30000);
  });

  test('spread that does not divide evenly rounds up, so it is fully recovered', () {
    final r = closeDay(base: 30000, cap: 0, spent: 10001, remaining: 900000, daysLeft: 4);
    // next = 30000 - 10001 = 19999 >= floor 15000, no spread
    expect(r.spread, 0);
    final r2 = closeDay(base: 30000, cap: 0, spent: 15001, remaining: 900000, daysLeft: 4);
    // next = 14999 < 15000 -> spread 1 over 3 days -> base drops by 1 (rounded up)
    expect(r2.spread, 1);
    expect(r2.base, 29999);
  });

  test('base never goes negative', () {
    final r = closeDay(base: 1000, cap: 0, spent: 1000000, remaining: 900000, daysLeft: 3);
    expect(r.base, greaterThanOrEqualTo(0));
    expect(r.next, greaterThanOrEqualTo(0));
  });

  test('remaining below zero gives a zero cap', () {
    final r = closeDay(base: 30000, cap: 30000, spent: 0, remaining: -500, daysLeft: 5);
    expect(r.next, 0);
  });
}
