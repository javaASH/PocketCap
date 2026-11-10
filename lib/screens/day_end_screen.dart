import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../budget/budget_controller.dart';
import '../budget/day_summary.dart';

class DayEndScreen extends StatelessWidget {
  const DayEndScreen({super.key, required this.c});
  final BudgetController c;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Widget summaryCard(String heading, DaySummary s) => Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                Text(heading, style: theme.textTheme.labelMedium?.copyWith(letterSpacing: 1.2)),
                Text(s.title,
                    style: theme.textTheme.titleLarge?.copyWith(color: s.over ? theme.colorScheme.error : null)),
                Text(s.body, style: theme.textTheme.bodyLarge?.copyWith(height: 1.5)),
              ],
            ),
          ),
        );

    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final tonight = c.tonightSummary, last = c.lastNightSummary;
        return Scaffold(
          appBar: AppBar(title: const Text('Day end')),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (tonight != null) summaryCard('TONIGHT, IF THE DAY ENDED NOW', tonight),
                const SizedBox(height: 8),
                Text('PocketCap sends you this around 10 pm.', style: theme.textTheme.bodySmall),
                const SizedBox(height: 16),
                if (last != null) summaryCard('LAST NIGHT', last),
                if (kDebugMode) ...[
                  const SizedBox(height: 24),
                  OutlinedButton(
                    onPressed: () async {
                      await c.sendTestNotification();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Test notification in about a minute. Lock your phone to see it.')));
                      }
                    },
                    child: const Text('Send a test notification (debug only)'),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
