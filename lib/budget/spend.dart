class Spend {
  const Spend({this.id, required this.day, required this.amountPaise, required this.category, this.note = '', required this.createdAt});

  final int? id;
  final DateTime day; // UTC midnight of the budget day
  final int amountPaise;
  final String category;
  final String note;
  final DateTime createdAt;

  Spend withId(int id) =>
      Spend(id: id, day: day, amountPaise: amountPaise, category: category, note: note, createdAt: createdAt);
}

int dailySpent(Iterable<Spend> spends, Set<String> daily) =>
    spends.where((s) => daily.contains(s.category)).fold(0, (a, s) => a + s.amountPaise);

int needsSpent(Iterable<Spend> spends, Set<String> daily) =>
    spends.where((s) => !daily.contains(s.category)).fold(0, (a, s) => a + s.amountPaise);

/// Daily-cap spends grouped by category, in the order first spent.
Map<String, int> dailyBreakdown(Iterable<Spend> spends, Set<String> daily) {
  final out = <String, int>{};
  for (final s in spends.where((s) => daily.contains(s.category))) {
    out[s.category] = (out[s.category] ?? 0) + s.amountPaise;
  }
  return out;
}
