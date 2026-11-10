import 'package:flutter/material.dart';

import 'budget/budget_controller.dart';
import 'budget/budget_store.dart';
import 'notifications/day_end_notifier.dart';
import 'screens/add_spend_screen.dart';
import 'screens/day_end_screen.dart';
import 'screens/plan_screen.dart';
import 'screens/today_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PocketCapApp());
}

class PocketCapApp extends StatefulWidget {
  const PocketCapApp({super.key});

  @override
  State<PocketCapApp> createState() => _PocketCapAppState();
}

class _PocketCapAppState extends State<PocketCapApp> {
  late Future<BudgetController> _ready = _open();
  BudgetController? _controller;
  // Closes days that passed while the app was in the background.
  late final _lifecycle = AppLifecycleListener(onResume: () => _controller?.refresh());

  Future<BudgetController> _open() async {
    final scheduler = LocalDayEndScheduler();
    try {
      await scheduler.init();
    } catch (e) {
      debugPrint('Notifications unavailable: $e'); // the app still works without the 10 pm reminder
    }
    final c = BudgetController(await BudgetStore.open(), scheduler: scheduler);
    await c.load();
    _lifecycle.hashCode; // create the listener once data is loaded
    return _controller = c;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFFF2A900); // marigold
    return MaterialApp(
      title: 'PocketCap',
      theme: ThemeData(colorSchemeSeed: seed),
      darkTheme: ThemeData(colorSchemeSeed: seed, brightness: Brightness.dark),
      home: FutureBuilder<BudgetController>(
        future: _ready,
        builder: (context, snap) {
          if (snap.hasError) {
            return Scaffold(
              body: Center(
                child: Column(mainAxisSize: MainAxisSize.min, spacing: 12, children: [
                  const Text("PocketCap couldn't open your data."),
                  FilledButton(onPressed: () => setState(() => _ready = _open()), child: const Text('Try again')),
                ]),
              ),
            );
          }
          final c = snap.data;
          if (c == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
          return ListenableBuilder(
            listenable: c,
            builder: (context, _) {
              final s = c.settings;
              if (s == null || c.state == null) return PlanScreen(onSave: c.saveSettings);
              void push(Widget Function(BuildContext) page) =>
                  Navigator.of(context).push(MaterialPageRoute<void>(builder: page));
              return TodayScreen(
                c: c,
                onAddSpend: () => push((_) => AddSpendScreen(
                      dailyCategories: s.dailyCategories,
                      onSave: (amount, cat, note) => c.addSpend(amountPaise: amount, category: cat, note: note),
                    )),
                onDayEnd: () => push((_) => DayEndScreen(c: c)),
                onEditPlan: () => push((route) => PlanScreen(
                      initial: s,
                      onSave: (next) async {
                        await c.saveSettings(next);
                        if (route.mounted) Navigator.of(route).pop();
                      },
                    )),
              );
            },
          );
        },
      ),
    );
  }
}
