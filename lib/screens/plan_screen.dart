import 'package:flutter/material.dart';

import '../budget/budget_engine.dart';
import '../budget/categories.dart';
import '../budget/money.dart';
import '../budget/pay_period.dart';
import '../budget/plan.dart';
import '../ui/theme.dart';

const _salaryMissing = 'Enter your monthly take-home salary.';

const _planInfo = {
  PlanKind.starter: ('Starter', '50% needs · 30% lifestyle · 20% savings'),
  PlanKind.wealth: ('Wealth Builder', '40 needs · 20 lifestyle · 25 savings · 10 goals · 5 giving'),
  PlanKind.custom: ('Custom', 'Set your own percentages'),
};

const _bucketLabel = {
  Bucket.needs: 'Needs',
  Bucket.lifestyle: 'Lifestyle',
  Bucket.savings: 'Savings',
  Bucket.goals: 'Goals',
  Bucket.giving: 'Giving',
};

class PlanScreen extends StatefulWidget {
  const PlanScreen({super.key, this.initial, required this.onSave, this.now = DateTime.now, this.all = categories});

  final Settings? initial;
  final Future<void> Function(Settings) onSave;
  final DateTime Function() now;

  /// Every category shown in the daily-cap picker: built-ins plus the user's own tags.
  final List<Category> all;

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  late final Settings? init = widget.initial;
  late final income = TextEditingController(text: init == null ? '' : '${init!.incomePaise ~/ 100}');
  late final fixed = TextEditingController(text: init == null ? '' : '${init!.fixedBillsPaise ~/ 100}');
  late PlanKind kind = presets.entries
      .firstWhere(
        (e) => _samePct(e.value, init?.percentages ?? presets[PlanKind.starter]!),
        orElse: () => const MapEntry(PlanKind.custom, {}),
      )
      .key;
  late final pct = {
    for (final b in Bucket.values) b: TextEditingController(text: '${(init?.percentages ?? presets[PlanKind.starter]!)[b] ?? 0}'),
  };
  late int payDay = init?.payDay ?? 1;
  late Set<String> daily = {...(init?.dailyCategories ?? defaultDailyCategories)};
  bool tried = false;
  bool saving = false;

  static bool _samePct(Percentages a, Percentages b) => Bucket.values.every((k) => (a[k] ?? 0) == (b[k] ?? 0));

  @override
  void dispose() {
    for (final c in [income, fixed, ...pct.values]) {
      c.dispose();
    }
    super.dispose();
  }

  Percentages get _percentages =>
      kind == PlanKind.custom ? {for (final b in Bucket.values) b: int.tryParse(pct[b]!.text.trim()) ?? 0} : presets[kind]!;

  int? get _incomePaise {
    final v = parseRupees(income.text);
    return v == null || v == 0 ? null : v;
  }

  int? get _fixedPaise => fixed.text.trim().isEmpty ? 0 : parseRupees(fixed.text);

  List<String> get _errors => [
    if (_incomePaise == null) _salaryMissing,
    ?validatePercentages(_percentages),
    if (_fixedPaise == null) 'Enter fixed bills as a number, or leave it empty.',
    if (daily.isEmpty) 'Pick at least one category for the daily cap.',
  ];

  void _pickPlan(PlanKind k) => setState(() {
    if (k == PlanKind.custom && kind != PlanKind.custom) {
      final from = presets[kind]!; // start the custom split from the plan they had
      for (final b in Bucket.values) {
        pct[b]!.text = '${from[b]}';
      }
    }
    kind = k;
  });

  Future<void> _save() async {
    setState(() => tried = true);
    if (_errors.isNotEmpty) return;
    setState(() => saving = true);
    try {
      await widget.onSave(
        Settings(
          incomePaise: _incomePaise!,
          percentages: _percentages,
          fixedBillsPaise: _fixedPaise!,
          payDay: payDay,
          dailyCategories: daily,
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Your plan wasn\'t saved. Try again.')));
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final errors = _errors.where((e) => tried || e != _salaryMissing).toList();
    void changed(String _) => setState(() {});

    return Scaffold(
      appBar: AppBar(title: Text(init == null ? 'Set up your plan' : 'Your plan')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              TextField(
                key: const Key('income'),
                controller: income,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Monthly take-home salary (₹)', border: OutlineInputBorder()),
                onChanged: changed,
              ),
              Text('Pick a plan', style: theme.textTheme.titleSmall),
              for (final k in PlanKind.values)
                Card(
                  margin: EdgeInsets.zero,
                  // Marigold text on white is hard to read, so selection shows as a marigold border instead.
                  shape: kind == k
                      ? RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22),
                          side: BorderSide(color: theme.colorScheme.primary, width: 2),
                        )
                      : null,
                  child: ListTile(
                    key: Key('plan-${k.name}'),
                    selected: kind == k,
                    selectedColor: theme.colorScheme.onSurface,
                    leading: Icon(
                      kind == k ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                      color: kind == k ? theme.colorScheme.primary : null,
                    ),
                    title: Text(_planInfo[k]!.$1),
                    subtitle: Text(_planInfo[k]!.$2),
                    onTap: () => _pickPlan(k),
                  ),
                ),
              if (kind == PlanKind.custom)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final b in Bucket.values)
                      SizedBox(
                        width: 104,
                        child: TextField(
                          key: Key('pct-${b.name}'),
                          controller: pct[b],
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(labelText: '${_bucketLabel[b]} %', border: const OutlineInputBorder()),
                          onChanged: changed,
                        ),
                      ),
                  ],
                ),
              TextField(
                key: const Key('fixed'),
                controller: fixed,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Fixed monthly bills: rent, EMI, electricity, phone (₹)',
                  border: OutlineInputBorder(),
                ),
                onChanged: changed,
              ),
              DropdownButtonFormField<int>(
                key: const Key('payday'),
                initialValue: payDay,
                decoration: const InputDecoration(labelText: 'Salary arrives on day', border: OutlineInputBorder()),
                items: [for (var d = 1; d <= 31; d++) DropdownMenuItem(value: d, child: Text('$d'))],
                onChanged: (v) => setState(() => payDay = v ?? payDay),
              ),
              Text('Which spends use your daily cap?', style: theme.textTheme.titleSmall),
              Text(
                'Pick everyday spends like coffee, food and travel. Leave groceries, bills and health '
                'unticked: they come out of your monthly needs budget instead.',
                style: theme.textTheme.bodySmall,
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final c in widget.all)
                    FilterChip(
                      label: Text('${c.icon} ${c.label}'),
                      labelStyle: chipLabelStyle(context, selected: daily.contains(c.id)),
                      selected: daily.contains(c.id),
                      onSelected: (on) => setState(() => on ? daily.add(c.id) : daily.remove(c.id)),
                    ),
                ],
              ),
              if (errors.isNotEmpty)
                for (final e in errors) Text(e, style: TextStyle(color: theme.colorScheme.error))
              else if (_incomePaise != null)
                _Preview(incomePaise: _incomePaise!, pct: _percentages, fixedPaise: _fixedPaise!, payDay: payDay, today: widget.now()),
              FilledButton(
                key: const Key('save'),
                onPressed: saving ? null : _save,
                child: Text(init == null ? 'Save plan and start today' : 'Save changes'),
              ),
              Text('These splits are general guidance, not personal financial advice.', style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.incomePaise, required this.pct, required this.fixedPaise, required this.payDay, required this.today});
  final int incomePaise;
  final Percentages pct;
  final int fixedPaise;
  final int payDay;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final split = splitIncome(incomePaise, pct);
    final period = periodFor(payDay, today);
    final left = period.daysLeft(today);
    final life = split[Bucket.lifestyle]!;
    final cap =
        'Daily cap: ${formatInr(life ~/ left)} a day'
        '${left < period.totalDays ? ' (your ${formatInr(life)} lifestyle budget spread over the $left days left until payday)' : ''}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        for (final b in Bucket.values)
          if ((pct[b] ?? 0) > 0)
            Row(
              children: [
                Expanded(child: Text('${_bucketLabel[b]} (${pct[b]}%)')),
                Text(
                  formatInr(split[b]!),
                  style: const TextStyle(fontWeight: FontWeight.w600, fontFeatures: [FontFeature.tabularFigures()]),
                ),
              ],
            ),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: theme.colorScheme.secondaryContainer, borderRadius: BorderRadius.circular(10)),
          child: Text(cap, style: TextStyle(color: theme.colorScheme.onSecondaryContainer)),
        ),
        if (fixedPaise > split[Bucket.needs]!)
          Text(
            'Your fixed bills (${formatInr(fixedPaise)}) are more than your needs budget (${formatInr(split[Bucket.needs]!)}). '
            'Try a plan with a bigger needs share, or set a custom split.',
            style: TextStyle(color: theme.colorScheme.error),
          ),
      ],
    );
  }
}
