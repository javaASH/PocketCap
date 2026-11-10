class DayResult {
  const DayResult({required this.next, required this.base, required this.spread});
  final int next; // tomorrow's cap
  final int base; // base cap for the rest of the period
  final int spread; // overspend moved off tomorrow onto later days
}

/// Closes a day (all amounts in paise). Leftover carries to tomorrow, overspend comes off
/// tomorrow; tomorrow never drops below half the base, and anything below that floor is
/// spread over the days after tomorrow. [daysLeft] counts days after today in the period.
DayResult closeDay({
  required int base,
  required int cap,
  required int spent,
  required int remaining,
  required int daysLeft,
}) {
  if (daysLeft <= 0) return DayResult(next: 0, base: base, spread: 0);
  var next = base + cap - spent;
  var spread = 0;
  final floor = base ~/ 2;
  if (next < floor) {
    spread = floor - next;
    next = floor;
    final later = daysLeft - 1;
    if (later > 0) base = (base - (spread + later - 1) ~/ later).clamp(0, base); // round up
  }
  next = next.clamp(0, remaining < 0 ? 0 : remaining);
  return DayResult(next: next, base: base, spread: spread);
}
