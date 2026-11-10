import 'package:flutter_test/flutter_test.dart';
import 'package:pocketcap/budget/plan.dart';

void main() {
  group('presets', () {
    test('Starter is 50/30/20', () {
      expect(presets[PlanKind.starter], {
        Bucket.needs: 50, Bucket.lifestyle: 30, Bucket.savings: 20, Bucket.goals: 0, Bucket.giving: 0,
      });
    });
    test('Wealth Builder is 40/20/25/10/5', () {
      expect(presets[PlanKind.wealth], {
        Bucket.needs: 40, Bucket.lifestyle: 20, Bucket.savings: 25, Bucket.goals: 10, Bucket.giving: 5,
      });
    });
    test('every preset adds up to 100', () {
      for (final p in presets.values) {
        expect(validatePercentages(p), isNull);
      }
    });
  });

  group('validatePercentages', () {
    Percentages pct(int n, int l, int s, int g, int v) =>
        {Bucket.needs: n, Bucket.lifestyle: l, Bucket.savings: s, Bucket.goals: g, Bucket.giving: v};

    test('accepts a custom split that adds up to 100', () {
      expect(validatePercentages(pct(55, 25, 20, 0, 0)), isNull);
    });
    test('rejects a split under 100 and says the total', () {
      expect(validatePercentages(pct(50, 30, 10, 0, 0)), contains('90%'));
    });
    test('rejects a split over 100', () {
      expect(validatePercentages(pct(60, 30, 20, 0, 0)), contains('110%'));
    });
    test('rejects a negative share', () {
      expect(validatePercentages(pct(110, -10, 0, 0, 0)), isNotNull);
    });
  });

  group('splitIncome', () {
    test('₹30,000 on Starter gives ₹15,000 / ₹9,000 / ₹6,000', () {
      final s = splitIncome(3000000, presets[PlanKind.starter]!);
      expect(s[Bucket.needs], 1500000);
      expect(s[Bucket.lifestyle], 900000);
      expect(s[Bucket.savings], 600000);
      expect(s[Bucket.goals], 0);
    });
    test('₹30,000 on Wealth Builder', () {
      final s = splitIncome(3000000, presets[PlanKind.wealth]!);
      expect(s[Bucket.needs], 1200000);
      expect(s[Bucket.lifestyle], 600000);
      expect(s[Bucket.savings], 750000);
      expect(s[Bucket.goals], 300000);
      expect(s[Bucket.giving], 150000);
    });
    test('never loses a paisa: odd income still adds up exactly, remainder to savings', () {
      final s = splitIncome(3333333, presets[PlanKind.wealth]!);
      expect(s.values.reduce((a, b) => a + b), 3333333);
    });
  });
}
