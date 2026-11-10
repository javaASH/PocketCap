enum PlanKind { starter, wealth, custom }

enum Bucket { needs, lifestyle, savings, goals, giving }

typedef Percentages = Map<Bucket, int>;

const Map<PlanKind, Percentages> presets = {
  PlanKind.starter: {Bucket.needs: 50, Bucket.lifestyle: 30, Bucket.savings: 20, Bucket.goals: 0, Bucket.giving: 0},
  PlanKind.wealth: {Bucket.needs: 40, Bucket.lifestyle: 20, Bucket.savings: 25, Bucket.goals: 10, Bucket.giving: 5},
};

/// Returns a message the user can act on, or null when the split is valid.
String? validatePercentages(Percentages p) {
  if (p.values.any((v) => v < 0 || v > 100)) return 'Each share must be between 0% and 100%.';
  final total = p.values.fold(0, (a, b) => a + b);
  if (total != 100) return 'Your percentages add up to $total%. They need to add up to 100%.';
  return null;
}

/// Splits income (paise) by percentage. Rounding remainder goes to savings so nothing is lost.
Map<Bucket, int> splitIncome(int incomePaise, Percentages p) {
  final out = {for (final b in Bucket.values) b: incomePaise * (p[b] ?? 0) ~/ 100};
  out[Bucket.savings] = out[Bucket.savings]! + incomePaise - out.values.fold(0, (a, b) => a + b);
  return out;
}
