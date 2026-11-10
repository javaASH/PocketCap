import 'pay_period.dart';
import 'plan.dart';
import 'rollover.dart';

class Settings {
  const Settings({
    required this.incomePaise,
    required this.percentages,
    required this.fixedBillsPaise,
    required this.payDay,
    required this.dailyCategories,
  });
  final int incomePaise;
  final Percentages percentages;
  final int fixedBillsPaise;
  final int payDay;
  final Set<String> dailyCategories;

  int get lifestylePaise => splitIncome(incomePaise, percentages)[Bucket.lifestyle]!;

  Settings copyWith({int? incomePaise, Percentages? percentages, int? fixedBillsPaise, int? payDay, Set<String>? dailyCategories}) =>
      Settings(
        incomePaise: incomePaise ?? this.incomePaise,
        percentages: percentages ?? this.percentages,
        fixedBillsPaise: fixedBillsPaise ?? this.fixedBillsPaise,
        payDay: payDay ?? this.payDay,
        dailyCategories: dailyCategories ?? this.dailyCategories,
      );

  Map<String, Object> toJson() => {
        'incomePaise': incomePaise,
        'percentages': {for (final e in percentages.entries) e.key.name: e.value},
        'fixedBillsPaise': fixedBillsPaise,
        'payDay': payDay,
        'dailyCategories': dailyCategories.toList(),
      };

  factory Settings.fromJson(Map<String, dynamic> j) => Settings(
        incomePaise: j['incomePaise'] as int,
        percentages: {for (final b in Bucket.values) b: (j['percentages'] as Map)[b.name] as int? ?? 0},
        fixedBillsPaise: j['fixedBillsPaise'] as int,
        payDay: j['payDay'] as int,
        dailyCategories: {...(j['dailyCategories'] as List).cast<String>()},
      );
}

/// Where the budget stands on [day] (the current, not yet closed day).
class BudgetState {
  const BudgetState({required this.periodStart, required this.day, required this.base, required this.cap, required this.lifeSpent});
  final DateTime periodStart;
  final DateTime day;
  final int base;
  final int cap;
  final int lifeSpent; // daily-cap spending in this period before [day]

  Map<String, Object> toJson() => {
        'periodStart': periodStart.toIso8601String(),
        'day': day.toIso8601String(),
        'base': base,
        'cap': cap,
        'lifeSpent': lifeSpent,
      };

  factory BudgetState.fromJson(Map<String, dynamic> j) => BudgetState(
        periodStart: DateTime.parse(j['periodStart'] as String),
        day: DateTime.parse(j['day'] as String),
        base: j['base'] as int,
        cap: j['cap'] as int,
        lifeSpent: j['lifeSpent'] as int,
      );
}

class ClosedDay {
  const ClosedDay({required this.day, required this.cap, required this.spent, required this.next, required this.spread});
  final DateTime day;
  final int cap;
  final int spent;
  final int next;
  final int spread;
}

class PeriodEnd {
  const PeriodEnd({required this.start, required this.end, required this.leftoverToSavings});
  final DateTime start;
  final DateTime end;
  final int leftoverToSavings;
}

class AdvanceResult {
  const AdvanceResult(this.state, this.closed, this.periodsEnded);
  final BudgetState state;
  final List<ClosedDay> closed;
  final List<PeriodEnd> periodsEnded;
}

/// Starts budgeting on [today]: the lifestyle budget is spread over the days left in the period.
BudgetState startPeriod(Settings s, DateTime today) => _fresh(s, dateOnly(today), 0);

BudgetState _fresh(Settings s, DateTime day, int lifeSpent) {
  final p = periodFor(s.payDay, day);
  final base = (s.lifestylePaise - lifeSpent).clamp(0, s.lifestylePaise) ~/ p.daysLeft(day);
  return BudgetState(periodStart: p.start, day: day, base: base, cap: base, lifeSpent: lifeSpent);
}

/// Recalculates after settings change (income, plan or pay day), keeping what was already spent.
BudgetState rebase(Settings s, BudgetState st) {
  final samePeriod = periodFor(s.payDay, st.day).start == st.periodStart;
  return _fresh(s, st.day, samePeriod ? st.lifeSpent : 0);
}

/// Closes every day from [st.day] up to (not including) [today], in order.
/// [spentOn] returns the daily-cap spending for a date. Safe to call repeatedly.
AdvanceResult advanceTo(Settings s, BudgetState st, DateTime today, int Function(DateTime day) spentOn) {
  final target = dateOnly(today);
  final closed = <ClosedDay>[];
  final ended = <PeriodEnd>[];
  while (st.day.isBefore(target)) {
    final p = periodFor(s.payDay, st.day);
    final spent = spentOn(st.day);
    final lifeSpent = st.lifeSpent + spent;
    final r = closeDay(
      base: st.base,
      cap: st.cap,
      spent: spent,
      remaining: s.lifestylePaise - lifeSpent,
      daysLeft: p.daysLeft(st.day) - 1,
    );
    closed.add(ClosedDay(day: st.day, cap: st.cap, spent: spent, next: r.next, spread: r.spread));
    final nextDay = st.day.add(const Duration(days: 1));
    if (nextDay.isAfter(p.end)) {
      final left = s.lifestylePaise - lifeSpent;
      ended.add(PeriodEnd(start: p.start, end: p.end, leftoverToSavings: left > 0 ? left : 0));
      st = _fresh(s, nextDay, 0);
    } else {
      st = BudgetState(periodStart: p.start, day: nextDay, base: r.base, cap: r.next, lifeSpent: lifeSpent);
    }
  }
  return AdvanceResult(st, closed, ended);
}
