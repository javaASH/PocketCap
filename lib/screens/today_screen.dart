import 'package:flutter/material.dart';

import '../budget/budget_controller.dart';
import '../budget/categories.dart';
import '../budget/money.dart';
import '../budget/pay_period.dart';
import '../budget/plan.dart';
import '../budget/spend.dart';
import '../capture/captured.dart';
import '../ui/logo.dart';
import '../ui/ring_dial.dart';
import '../ui/theme.dart';

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
String _date(DateTime d) => '${d.day} ${_months[d.month - 1]}';

class TodayScreen extends StatelessWidget {
  const TodayScreen({
    super.key,
    required this.c,
    required this.onAddSpend,
    required this.onDayEnd,
    required this.onEditPlan,
    required this.onToggleTheme,
    required this.onCaptureSetup,
  });

  final BudgetController c;
  final VoidCallback onAddSpend;
  final VoidCallback onDayEnd;
  final VoidCallback onEditPlan;
  final VoidCallback onCaptureSetup;

  /// Called with the brightness currently shown; the app switches to the other one.
  final ValueChanged<Brightness> onToggleTheme;

  void _delete(BuildContext context, Spend s) {
    c.deleteSpend(s);
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Deleted ${formatInr(s.amountPaise)}'),
        action: SnackBarAction(label: 'Undo', onPressed: () => c.restoreSpend(s)),
      ),
    );
  }

  // Rebuilds itself when spends or captured payments change.
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: c, builder: (context, _) => _build(context));

  Widget _build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final settings = c.settings!, state = c.state!;
    final carried = state.cap - state.base;
    final split = splitIncome(settings.incomePaise, settings.percentages);
    final period = periodFor(settings.payDay, state.day);
    final spends = c.todaySpends.reversed.toList(); // newest first
    final byId = {for (final x in c.allCategories) x.id: x};
    final day = state.day;

    return Container(
      decoration: const BoxDecoration(
        image: DecorationImage(image: AssetImage('assets/images/home_bg.png'), fit: BoxFit.cover),
      ),
      child: Theme(
        // Panels let a little of the background image show through.
        data: theme.copyWith(cardTheme: theme.cardTheme.copyWith(color: scheme.surface.withValues(alpha: 0.86))),
        child: Scaffold(
          // The scaffold colour acts as a scrim over the image: text stays readable, image stays visible.
          backgroundColor: theme.scaffoldBackgroundColor.withValues(alpha: dark ? 0.30 : 0.78),
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            titleSpacing: 16,
            title: Row(
              spacing: 10,
              children: [
                PocketCapLogo(size: 30, coin: dark ? Brand.cream : Brand.navy, stitch: dark ? Brand.navy : Brand.cream),
                const Text('PocketCap'),
              ],
            ),
            actions: [
              IconButton(
                onPressed: () => onToggleTheme(theme.brightness),
                icon: Icon(dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
                tooltip: dark ? 'Switch to light theme' : 'Switch to dark theme',
              ),
              Builder(
                builder: (context) => IconButton(
                  onPressed: () => Scaffold.of(context).openEndDrawer(),
                  icon: const Icon(Icons.menu_rounded),
                  tooltip: 'Menu',
                ),
              ),
              const SizedBox(width: 4),
            ],
          ),
          endDrawer: _MenuPanel(onEditPlan: onEditPlan, onDayEnd: onDayEnd, onCaptureSetup: onCaptureSetup),
          floatingActionButton: FloatingActionButton.extended(
            key: const Key('add-spend'),
            onPressed: onAddSpend,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add spend'),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 104),
              children: [
                Text(
                  '${_weekdays[day.weekday - 1]}, ${_date(day)} · day ${period.totalDays - period.daysLeft(day) + 1} of ${period.totalDays}',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 16),
                Center(
                  child: RingDial(left: c.leftToday, cap: state.cap),
                ),
                const SizedBox(height: 16),
                if (carried.abs() >= 100)
                  Center(
                    child: _Pill(
                      text: carried > 0
                          ? '+${formatInr(carried)} carried from earlier days'
                          : '${formatInr(-carried)} less after overspending',
                      color: carried > 0 ? Brand.good : scheme.error,
                    ),
                  ),
                if (c.toTag.isNotEmpty) ...[const SizedBox(height: 28), _ToTagCard(c: c)],
                const SizedBox(height: 28),
                Row(
                  children: [
                    Expanded(child: Text('Today', style: theme.textTheme.titleLarge)),
                    Text('${formatInr(c.spentToday)} spent', style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                  ],
                ),
                const SizedBox(height: 10),
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: spends.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(20),
                          child: Row(
                            spacing: 14,
                            children: [
                              Icon(Icons.receipt_long_outlined, color: scheme.onSurfaceVariant),
                              Expanded(
                                child: Text(
                                  'Nothing yet today. Tap Add spend after you pay for something.',
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ),
                            ],
                          ),
                        )
                      : Column(
                          children: [
                            for (final (i, s) in spends.indexed) ...[
                              if (i > 0) const Divider(indent: 72),
                              Dismissible(
                                key: ValueKey(s.id),
                                direction: DismissDirection.endToStart,
                                background: Container(
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.only(right: 20),
                                  color: scheme.errorContainer,
                                  child: Icon(Icons.delete_outline, color: scheme.error),
                                ),
                                onDismissed: (_) => _delete(context, s),
                                child: _SpendTile(spend: s, daily: settings.dailyCategories.contains(s.category), cat: byId[s.category]),
                              ),
                            ],
                          ],
                        ),
                ),
                if (spends.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8, left: 4),
                    child: Text('Swipe left on a spend to delete it.', style: theme.textTheme.bodySmall),
                  ),
                const SizedBox(height: 28),
                Text('This pay period', style: theme.textTheme.titleLarge),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 18,
                      children: [
                        Text(
                          '${_date(period.start)} – ${_date(period.end)} · ${period.daysLeft(day)} days left',
                          style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                        _Bar(
                          name: 'Needs',
                          used: settings.fixedBillsPaise + c.needsSpentThisPeriod,
                          total: split[Bucket.needs]!,
                          note: 'Fixed bills ${formatInr(settings.fixedBillsPaise)} plus other needs',
                        ),
                        _Bar(
                          name: 'Lifestyle',
                          used: state.lifeSpent + c.spentToday,
                          total: split[Bucket.lifestyle]!,
                          note: 'Your daily cap comes out of this',
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final (name, b) in [('Savings', Bucket.savings), ('Goals', Bucket.goals), ('Giving', Bucket.giving)])
                              if (split[b]! > 0) _Pill(text: '$name · set aside ${formatInr(split[b]!)}', color: scheme.secondary),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Side panel that slides in from the right: app name on top, then the app's sections.
class _MenuPanel extends StatelessWidget {
  const _MenuPanel({required this.onEditPlan, required this.onDayEnd, required this.onCaptureSetup});
  final VoidCallback onEditPlan;
  final VoidCallback onDayEnd;
  final VoidCallback onCaptureSetup;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    void go(VoidCallback open) {
      Navigator.of(context).pop(); // close the panel first
      open();
    }

    Widget item(IconData icon, String title, String subtitle, VoidCallback open) => ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      leading: CircleAvatar(
        backgroundColor: theme.colorScheme.secondaryContainer,
        foregroundColor: theme.colorScheme.onSurface,
        child: Icon(icon, size: 22),
      ),
      title: Text(title, style: theme.textTheme.titleMedium),
      subtitle: Text(subtitle, style: theme.textTheme.bodySmall),
      onTap: () => go(open),
    );

    return Drawer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: Brand.navy,
            padding: EdgeInsets.fromLTRB(24, MediaQuery.paddingOf(context).top + 28, 24, 24),
            child: Row(
              spacing: 14,
              children: [
                const PocketCapLogo(size: 52),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text('PocketCap', style: theme.textTheme.headlineSmall?.copyWith(color: Colors.white)),
                      Text(
                        'Your daily spending cap',
                        style: theme.textTheme.bodySmall?.copyWith(color: Brand.cream.withValues(alpha: 0.75)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          item(Icons.tune, 'Your plan', 'Salary, split and daily cap', onEditPlan),
          item(Icons.nightlight_outlined, 'Day end summary', "Tonight's summary and notification test", onDayEnd),
          item(Icons.sms_outlined, 'Automatic tracking', 'Catch payments from bank SMS and payment apps', onCaptureSetup),
        ],
      ),
    );
  }
}

/// Payments the phone caught that still need "what was it?".
class _ToTagCard extends StatelessWidget {
  const _ToTagCard({required this.c});
  final BudgetController c;

  static String _time(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: theme.colorScheme.primary, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 4),
            child: Row(
              children: [
                Expanded(child: Text('To tag', style: theme.textTheme.titleLarge)),
                Text('${c.toTag.length} waiting', style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          for (final cap in c.toTag)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
              leading: CircleAvatar(
                backgroundColor: theme.colorScheme.secondaryContainer,
                foregroundColor: theme.colorScheme.onSurface,
                child: const Icon(Icons.help_outline),
              ),
              title: Text(cap.merchant ?? 'Unknown payee', style: theme.textTheme.titleMedium),
              subtitle: Text(
                'Caught from ${cap.source == 'sms' ? 'bank SMS' : cap.source} · ${_time(cap.capturedAt)}',
                style: theme.textTheme.bodySmall,
              ),
              trailing: Text(formatInr(cap.amountPaise), style: theme.textTheme.titleLarge),
              onTap: () => _tagSheet(context, c, cap),
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

Future<void> _tagSheet(BuildContext context, BudgetController c, Captured cap) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true, // so the keyboard doesn't cover the note field
  builder: (sheet) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheet).bottom),
    child: _TagSheet(c: c, cap: cap),
  ),
);

/// "What was it?" for one caught payment: pick a tag (or make a new one), add a note, save.
class _TagSheet extends StatefulWidget {
  const _TagSheet({required this.c, required this.cap});
  final BudgetController c;
  final Captured cap;

  @override
  State<_TagSheet> createState() => _TagSheetState();
}

class _TagSheetState extends State<_TagSheet> {
  final note = TextEditingController();
  final newTag = TextEditingController();
  late String? picked = widget.c.suggestions[widget.cap.id];
  bool addingTag = false;
  bool saving = false;
  String? error;

  @override
  void dispose() {
    note.dispose();
    newTag.dispose();
    super.dispose();
  }

  Future<void> _createTag() async {
    final label = newTag.text.trim();
    if (label.isEmpty) return;
    final cat = await widget.c.createCategory(label);
    if (!mounted) return;
    setState(() {
      picked = cat.id;
      addingTag = false;
      newTag.clear();
    });
  }

  Future<void> _save() async {
    if (picked == null) {
      setState(() => error = 'Pick what it was.');
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    await widget.c.tagCaptured(widget.cap, picked!, note: note.text.trim());
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = widget.c, cap = widget.cap;
    final daily = c.settings!.dailyCategories;
    final all = c.allCategories;
    final ordered = [...all.where((x) => daily.contains(x.id)), ...all.where((x) => !daily.contains(x.id))];

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Text('${formatInr(cap.amountPaise)} to ${cap.merchant ?? 'someone'}', style: theme.textTheme.titleLarge),
            Text('What was it?', style: theme.textTheme.bodyLarge),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final cat in ordered)
                  ChoiceChip(
                    key: Key('tag-${cat.id}'),
                    label: Text('${cat.icon} ${cat.label}'),
                    labelStyle: chipLabelStyle(context, selected: picked == cat.id),
                    selected: picked == cat.id,
                    onSelected: (_) => setState(() {
                      picked = cat.id;
                      error = null;
                    }),
                  ),
                ActionChip(
                  key: const Key('tag-new'),
                  avatar: Icon(Icons.add, size: 18, color: theme.colorScheme.onSurface),
                  label: const Text('New tag'),
                  onPressed: () => setState(() => addingTag = true),
                ),
              ],
            ),
            if (addingTag)
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('new-tag-name'),
                      controller: newTag,
                      autofocus: true,
                      maxLength: 20,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(labelText: 'Name your tag', hintText: 'e.g. Rent, Pets, Gym', counterText: ''),
                      onSubmitted: (_) => _createTag(),
                    ),
                  ),
                  IconButton.filled(
                    key: const Key('new-tag-add'),
                    onPressed: _createTag,
                    icon: const Icon(Icons.check),
                    tooltip: 'Add tag',
                  ),
                ],
              ),
            TextField(
              key: const Key('tag-note'),
              controller: note,
              maxLength: 60,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'What exactly? (optional)', hintText: 'e.g. auto to office', counterText: ''),
            ),
            if (error != null) Text(error!, style: TextStyle(color: theme.colorScheme.error)),
            FilledButton(key: const Key('tag-save'), onPressed: saving ? null : _save, child: const Text('Save')),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                c.dismissCaptured(cap);
              },
              child: const Text('Not a spend'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpendTile extends StatelessWidget {
  const _SpendTile({required this.spend, required this.daily, this.cat});
  final Spend spend;
  final bool daily;
  final Category? cat;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = cat?.label ?? spend.category;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: CircleAvatar(
        radius: 22,
        backgroundColor: theme.colorScheme.secondaryContainer,
        child: Text(cat?.icon ?? '•', style: const TextStyle(fontSize: 20)),
      ),
      title: Text(spend.note.isEmpty ? label : spend.note, style: theme.textTheme.titleMedium),
      subtitle: Text(daily ? label : '$label · monthly needs', style: theme.textTheme.bodySmall),
      trailing: Text(formatInr(spend.amountPaise), style: theme.textTheme.titleLarge),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.name, required this.used, required this.total, required this.note});
  final String name;
  final int used;
  final int total;
  final String note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final over = used > total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Row(
          children: [
            Expanded(child: Text(name, style: theme.textTheme.titleMedium)),
            Text(
              '${formatInr(used)} of ${formatInr(total)}',
              style: theme.textTheme.bodyMedium?.copyWith(color: over ? theme.colorScheme.error : null),
            ),
          ],
        ),
        TweenAnimationBuilder<double>(
          tween: Tween(end: total > 0 ? (used / total).clamp(0.0, 1.0) : 1.0),
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => LinearProgressIndicator(
            value: v,
            minHeight: 10,
            borderRadius: BorderRadius.circular(10),
            color: over ? theme.colorScheme.error : null,
          ),
        ),
        Text(note, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
    decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(99)),
    child: Text(text, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: color, fontSize: 13)),
  );
}
