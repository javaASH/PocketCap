import 'package:flutter/material.dart';

import '../budget/budget_controller.dart';
import '../budget/categories.dart';
import '../budget/money.dart';
import '../budget/pay_period.dart';
import '../budget/plan.dart';
import '../budget/spend.dart';

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
String _date(DateTime d) => '${d.day} ${_months[d.month - 1]}';
final _byId = {for (final c in categories) c.id: c};

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key, required this.c, required this.onAddSpend, required this.onDayEnd, required this.onEditPlan});

  final BudgetController c;
  final VoidCallback onAddSpend;
  final VoidCallback onDayEnd;
  final VoidCallback onEditPlan;

  void _delete(BuildContext context, Spend s) {
    c.deleteSpend(s);
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: Text('Deleted ${formatInr(s.amountPaise)}'),
      action: SnackBarAction(label: 'Undo', onPressed: () => c.restoreSpend(s)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = c.settings!, state = c.state!;
    final left = c.leftToday, over = left < 0;
    final carried = state.cap - state.base;
    final split = splitIncome(settings.incomePaise, settings.percentages);
    final period = periodFor(settings.payDay, state.day);
    final spends = c.todaySpends.reversed.toList(); // newest first
    final used = state.cap > 0 ? (c.spentToday / state.cap).clamp(0.0, 1.0) : 1.0;

    Widget bar(String name, int usedPaise, int total, String note) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 6,
          children: [
            Row(children: [
              Expanded(child: Text(name, style: const TextStyle(fontWeight: FontWeight.w600))),
              Text('${formatInr(usedPaise)} of ${formatInr(total)}',
                  style: TextStyle(color: usedPaise > total ? theme.colorScheme.error : null)),
            ]),
            LinearProgressIndicator(
                value: total > 0 ? (usedPaise / total).clamp(0.0, 1.0) : 1.0, minHeight: 8, borderRadius: BorderRadius.circular(8)),
            Text(note, style: theme.textTheme.bodySmall),
          ],
        );

    return Scaffold(
      appBar: AppBar(
        title: const Text('PocketCap'),
        actions: [
          IconButton(onPressed: onDayEnd, icon: const Icon(Icons.nightlight_outlined), tooltip: 'Day end summary'),
          IconButton(onPressed: onEditPlan, icon: const Icon(Icons.tune), tooltip: 'Edit plan'),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add-spend'),
        onPressed: onAddSpend,
        icon: const Icon(Icons.add),
        label: const Text('Add spend'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    Text(over ? "OVER TODAY'S CAP BY" : 'LEFT TO SPEND TODAY',
                        style: theme.textTheme.labelMedium?.copyWith(letterSpacing: 1.2)),
                    Text(formatInr(left.abs()),
                        key: const Key('left-today'),
                        style: theme.textTheme.displayMedium
                            ?.copyWith(fontWeight: FontWeight.w800, color: over ? theme.colorScheme.error : null)),
                    LinearProgressIndicator(
                      value: used,
                      minHeight: 10,
                      borderRadius: BorderRadius.circular(10),
                      color: over ? theme.colorScheme.error : null,
                    ),
                    Text(
                      'Spent ${formatInr(c.spentToday)} of today\'s ${formatInr(state.cap)} cap'
                      '${carried.abs() >= 100 ? (carried > 0 ? ' · includes ${formatInr(carried)} carried over' : ' · ${formatInr(-carried)} less after overspending') : ''}',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text("Today's spends", style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            if (spends.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text('Nothing yet today. Tap Add spend after you pay for something.', style: theme.textTheme.bodyMedium),
              )
            else
              for (final s in spends)
                Dismissible(
                  key: ValueKey(s.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 16),
                    color: theme.colorScheme.errorContainer,
                    child: Icon(Icons.delete_outline, color: theme.colorScheme.onErrorContainer),
                  ),
                  onDismissed: (_) => _delete(context, s),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Text(_byId[s.category]?.icon ?? '•', style: const TextStyle(fontSize: 24)),
                    title: Text(s.note.isEmpty ? _byId[s.category]?.label ?? s.category : s.note),
                    subtitle: Text('${_byId[s.category]?.label ?? s.category}'
                        '${settings.dailyCategories.contains(s.category) ? '' : ' · counts toward monthly needs'}'),
                    trailing: Text(formatInr(s.amountPaise), style: theme.textTheme.titleMedium),
                  ),
                ),
            if (spends.isNotEmpty) Text('Swipe left on a spend to delete it.', style: theme.textTheme.bodySmall),
            const SizedBox(height: 16),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 16,
                  children: [
                    Text('This pay period: ${_date(period.start)} – ${_date(period.end)} · ${period.daysLeft(state.day)} days left',
                        style: theme.textTheme.titleSmall),
                    bar('Needs', settings.fixedBillsPaise + c.needsSpentThisPeriod, split[Bucket.needs]!,
                        'Fixed bills ${formatInr(settings.fixedBillsPaise)} plus other needs'),
                    bar('Lifestyle', state.lifeSpent + c.spentToday, split[Bucket.lifestyle]!, 'Your daily cap comes out of this'),
                    for (final (name, b) in [('Savings', Bucket.savings), ('Goals', Bucket.goals), ('Giving', Bucket.giving)])
                      if (split[b]! > 0)
                        Row(children: [
                          Expanded(child: Text(name, style: const TextStyle(fontWeight: FontWeight.w600))),
                          Text('Set aside ${formatInr(split[b]!)}'),
                        ]),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
