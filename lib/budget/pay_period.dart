/// A budget period runs from one pay date to the day before the next. Dates are UTC midnight.
class PayPeriod {
  const PayPeriod(this.start, this.end);
  final DateTime start;
  final DateTime end;

  int get totalDays => end.difference(start).inDays + 1;

  /// Days left including [today].
  int daysLeft(DateTime today) => end.difference(dateOnly(today)).inDays + 1;
}

DateTime dateOnly(DateTime t) => DateTime.utc(t.year, t.month, t.day);

int _daysInMonth(int y, int m) => DateTime.utc(y, m + 1, 0).day;

// Pay day past the month's end (e.g. 31 in Feb) falls on the last day.
DateTime _payDate(int y, int m, int payDay) {
  final first = DateTime.utc(y, m, 1); // normalises month overflow
  return DateTime.utc(first.year, first.month, payDay.clamp(1, _daysInMonth(first.year, first.month)));
}

PayPeriod periodFor(int payDay, DateTime date) {
  if (payDay < 1 || payDay > 31) throw ArgumentError.value(payDay, 'payDay', 'must be 1–31');
  final day = dateOnly(date);
  var start = _payDate(day.year, day.month, payDay);
  if (day.isBefore(start)) start = _payDate(day.year, day.month - 1, payDay);
  final next = _payDate(start.year, start.month + 1, payDay);
  return PayPeriod(start, next.subtract(const Duration(days: 1)));
}
