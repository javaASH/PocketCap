import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../budget/budget_controller.dart';
import '../budget/day_summary.dart';
import '../ui/theme.dart';

class DayEndScreen extends StatelessWidget {
  const DayEndScreen({super.key, required this.c});
  final BudgetController c;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Widget summaryCard(String heading, IconData icon, DaySummary s) {
      final accent = s.over ? theme.colorScheme.error : Brand.good;
      return Card(
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 6, color: accent),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 10,
                    children: [
                      Row(
                        spacing: 8,
                        children: [
                          Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
                          Text(heading, style: theme.textTheme.labelMedium),
                        ],
                      ),
                      Text(s.title, style: theme.textTheme.titleLarge?.copyWith(color: s.over ? accent : null)),
                      Text(s.body, style: theme.textTheme.bodyLarge?.copyWith(height: 1.6)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final tonight = c.tonightSummary, last = c.lastNightSummary;
        return Scaffold(
          appBar: AppBar(title: const Text('Day end')),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
              children: [
                if (tonight != null) summaryCard('TONIGHT, IF THE DAY ENDED NOW', Icons.nightlight_outlined, tonight),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 10, 4, 20),
                  child: Text('PocketCap sends you this around 10 pm.', style: theme.textTheme.bodySmall),
                ),
                if (last != null) summaryCard('LAST NIGHT', Icons.history, last),
                if (kDebugMode) ...[
                  const SizedBox(height: 24),
                  OutlinedButton(
                    onPressed: () async {
                      await c.sendTestNotification();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context)
                            .showSnackBar(const SnackBar(content: Text('Test notification sent. Pull down your notification shade.')));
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
