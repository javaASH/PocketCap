import 'budget_engine.dart';
import 'categories.dart';
import 'money.dart';
import 'pay_period.dart';
import 'rollover.dart';
import 'spend.dart';

class DaySummary {
  const DaySummary(this.title, this.body, {required this.over});
  final String title;
  final String body;
  final bool over;
}

final _byId = {for (final c in categories) c.id: c};

/// The day-end message. Used by both the 10 pm notification and the Day end screen.
DaySummary daySummary({
  required int cap,
  required int spent,
  required int next,
  required int spread,
  required Map<String, int> breakdown,
  required int? lifestyleLeft,
  required bool lastDay,
}) {
  final over = spent > cap;
  final title = spent == 0
      ? 'No spends logged today'
      : over
      ? 'You spent ${formatInr(spent)}, ${formatInr(spent - cap)} over your cap'
      : 'Nice! You spent ${formatInr(spent)} of ${formatInr(cap)}';

  final lines = <String>[];
  if (spent == 0) {
    lines.add("Spent something? Add it in PocketCap so tomorrow's cap is right.");
  } else {
    lines.add(
      breakdown.entries
          .map((e) {
            final c = _byId[e.key];
            return '${c?.icon ?? '•'} ${formatInr(e.value)} ${(c?.label ?? e.key).toLowerCase()}';
          })
          .join(' · '),
    );
    if (!over) lines.add('${formatInr(cap - spent)} under your cap${lastDay ? '.' : ', added to tomorrow.'}');
  }

  if (lastDay) {
    lines.add(
      lifestyleLeft == null
          ? 'Payday tomorrow. Leftover lifestyle money moves to savings.'
          : 'Payday tomorrow. ${formatInr(lifestyleLeft < 0 ? 0 : lifestyleLeft)} lifestyle left moves to savings.',
    );
  } else {
    lines.add("Tomorrow's cap: ${formatInr(next)}");
    if (spread > 0) lines.add('${formatInr(spread)} more is spread over the rest of the period, so no day drops to zero.');
    if (lifestyleLeft != null) lines.add('Lifestyle left this period: ${formatInr(lifestyleLeft)}');
  }
  return DaySummary(title, lines.join('\n'), over: over);
}

/// What tonight's summary says if the day ended now.
DaySummary tonight(Settings s, BudgetState st, List<Spend> todaySpends) {
  final spent = dailySpent(todaySpends, s.dailyCategories);
  final daysAfter = periodFor(s.payDay, st.day).daysLeft(st.day) - 1;
  final remaining = s.lifestylePaise - st.lifeSpent - spent;
  final r = closeDay(base: st.base, cap: st.cap, spent: spent, remaining: remaining, daysLeft: daysAfter);
  return daySummary(
    cap: st.cap,
    spent: spent,
    next: r.next,
    spread: r.spread,
    breakdown: dailyBreakdown(todaySpends, s.dailyCategories),
    lifestyleLeft: remaining,
    lastDay: daysAfter == 0,
  );
}
