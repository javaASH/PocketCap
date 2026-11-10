import 'package:flutter/material.dart';

import '../budget/categories.dart';
import '../budget/money.dart';

class AddSpendScreen extends StatefulWidget {
  const AddSpendScreen({super.key, required this.dailyCategories, required this.onSave});

  final Set<String> dailyCategories;
  final Future<void> Function(int amountPaise, String category, String note) onSave;

  @override
  State<AddSpendScreen> createState() => _AddSpendScreenState();
}

class _AddSpendScreenState extends State<AddSpendScreen> {
  final amount = TextEditingController();
  final note = TextEditingController();
  String? category;
  String? error;
  bool saving = false;

  @override
  void dispose() {
    amount.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final paise = parseRupees(amount.text);
    setState(() => error = paise == null || paise == 0
        ? 'Enter an amount above ₹0.'
        : category == null
            ? 'Pick what it was.'
            : null);
    if (error != null) return;
    setState(() => saving = true);
    try {
      await widget.onSave(paise!, category!, note.text.trim());
      if (mounted) await Navigator.of(context).maybePop();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("This spend wasn't saved. Try again.")));
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget _chip(Category c) => ChoiceChip(
        key: Key('cat-${c.id}'),
        label: Text('${c.icon} ${c.label}'),
        selected: category == c.id,
        onSelected: (_) => setState(() => category = c.id),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final daily = categories.where((c) => widget.dailyCategories.contains(c.id));
    final monthly = categories.where((c) => !widget.dailyCategories.contains(c.id));

    return Scaffold(
      appBar: AppBar(title: const Text('Add a spend')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              TextField(
                key: const Key('amount'),
                controller: amount,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: theme.textTheme.headlineMedium,
                decoration: const InputDecoration(labelText: 'Amount (₹)', border: OutlineInputBorder()),
              ),
              Text('What was it?', style: theme.textTheme.titleSmall),
              Wrap(spacing: 6, runSpacing: 6, children: daily.map(_chip).toList()),
              if (monthly.isNotEmpty) ...[
                Text("Monthly needs (don't use the daily cap)", style: theme.textTheme.bodySmall),
                Wrap(spacing: 6, runSpacing: 6, children: monthly.map(_chip).toList()),
              ],
              TextField(
                key: const Key('note'),
                controller: note,
                maxLength: 60,
                decoration: const InputDecoration(
                  labelText: 'What exactly? (optional)',
                  hintText: 'e.g. cold coffee with Riya',
                  border: OutlineInputBorder(),
                ),
              ),
              if (error != null) Text(error!, style: TextStyle(color: theme.colorScheme.error)),
              FilledButton(key: const Key('save'), onPressed: saving ? null : _save, child: const Text('Add spend')),
            ],
          ),
        ),
      ),
    );
  }
}
