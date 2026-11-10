import 'package:flutter_test/flutter_test.dart';
import 'package:pocketcap/budget/pay_period.dart';

DateTime d(int y, int m, int day) => DateTime.utc(y, m, day);

void main() {
  test('paid on the 1st: period is the calendar month', () {
    final p = periodFor(1, d(2026, 11, 10));
    expect(p.start, d(2026, 11, 1));
    expect(p.end, d(2026, 11, 30));
    expect(p.totalDays, 30);
    expect(p.daysLeft(d(2026, 11, 10)), 21); // includes today
  });

  test('paid on the 25th, before payday: period started last month', () {
    final p = periodFor(25, d(2026, 11, 10));
    expect(p.start, d(2026, 10, 25));
    expect(p.end, d(2026, 11, 24));
    expect(p.totalDays, 31);
  });

  test('paid on the 25th, on payday: a new period starts today', () {
    final p = periodFor(25, d(2026, 11, 25));
    expect(p.start, d(2026, 11, 25));
    expect(p.end, d(2026, 12, 24));
  });

  test('pay day 31 in February uses the last day of February', () {
    final p = periodFor(31, d(2027, 2, 15));
    expect(p.start, d(2027, 1, 31));
    expect(p.end, d(2027, 2, 27));
    expect(p.totalDays, 28);
  });

  test('pay day 31 on 28 Feb starts a new period', () {
    final p = periodFor(31, d(2027, 2, 28));
    expect(p.start, d(2027, 2, 28));
    expect(p.end, d(2027, 3, 30));
  });

  test('period crossing the new year', () {
    final p = periodFor(5, d(2027, 1, 2));
    expect(p.start, d(2026, 12, 5));
    expect(p.end, d(2027, 1, 4));
  });

  test('ignores the time of day', () {
    expect(periodFor(1, DateTime(2026, 11, 10, 23, 59)).start, d(2026, 11, 1));
  });

  test('rejects pay days outside 1–31', () {
    expect(() => periodFor(0, d(2026, 11, 10)), throwsArgumentError);
    expect(() => periodFor(32, d(2026, 11, 10)), throwsArgumentError);
  });
}
