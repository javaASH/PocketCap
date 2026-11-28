import 'package:flutter/material.dart';

import 'budget/budget_controller.dart';
import 'budget/budget_store.dart';
import 'notifications/day_end_notifier.dart';
import 'capture/capture_access.dart';
import 'screens/add_spend_screen.dart';
import 'screens/capture_setup_screen.dart';
import 'screens/day_end_screen.dart';
import 'screens/plan_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/today_screen.dart';
import 'ui/theme.dart';
import 'ui/theme_mode.dart';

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
  BudgetStore? _store;
  ThemeMode _themeMode = ThemeMode.system; // follows the phone until the user taps the moon/sun
  // Closes days that passed while the app was in the background.
  late final _lifecycle = AppLifecycleListener(onResume: () => _controller?.refresh());

  Future<BudgetController> _open() async {
    final scheduler = LocalDayEndScheduler();
    try {
      await scheduler.init();
    } catch (e) {
      debugPrint('Notifications unavailable: $e'); // the app still works without the 10 pm reminder
    }
    final store = _store = await BudgetStore.open();
    final saved = themeModeFromName(await store.loadThemeMode());
    if (mounted && saved != _themeMode) setState(() => _themeMode = saved);
    final c = BudgetController(store, scheduler: scheduler);
    await c.load();
    // A payment captured or tagged while the app is open shows up without reopening it.
    PlatformCaptureAccess.listen(() => c.refresh());
    _lifecycle.hashCode; // create the listener once data is loaded
    return _controller = c;
  }

  void _toggleTheme(Brightness current) {
    final next = toggledThemeMode(current);
    setState(() => _themeMode = next);
    // Remembering the choice is a nicety; a failed save must not break the switch.
    _store?.saveThemeMode(next.name).catchError((Object e) => debugPrint('Theme not saved: $e'));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PocketCap',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: _themeMode,
      home: FutureBuilder<BudgetController>(
        future: _ready,
        builder: (context, snap) => AnimatedSwitcher(
          // The logo shows only while loading, then fades into the app.
          duration: const Duration(milliseconds: 450),
          child: snap.hasError
              ? _LoadError(key: const ValueKey('error'), onRetry: () => setState(() => _ready = _open()))
              : snap.data == null
                  ? const SplashScreen(key: ValueKey('splash'))
                  : _Home(key: const ValueKey('home'), c: snap.data!, onToggleTheme: _toggleTheme),
        ),
      ),
    );
  }
}

class _Home extends StatelessWidget {
  const _Home({super.key, required this.c, required this.onToggleTheme});
  final BudgetController c;
  final ValueChanged<Brightness> onToggleTheme;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: c,
        builder: (context, _) {
          final s = c.settings;
          if (s == null || c.state == null) return PlanScreen(onSave: c.saveSettings);
          // First launch: explain and ask for tracking permissions once, right after the plan.
          if (!c.captureIntroSeen) {
            return CaptureSetupScreen(access: PlatformCaptureAccess(), onContinue: c.finishCaptureIntro);
          }
          void push(Widget Function(BuildContext) page) => Navigator.of(context).push(MaterialPageRoute<void>(builder: page));
          return TodayScreen(
            c: c,
            onAddSpend: () async {
              final recent = await c.recentSpends();
              if (!context.mounted) return;
              push((_) => AddSpendScreen(
                    dailyCategories: s.dailyCategories,
                    recent: recent,
                    onSave: (amount, cat, note) => c.addSpend(amountPaise: amount, category: cat, note: note),
                  ));
            },
            onDayEnd: () => push((_) => DayEndScreen(c: c)),
            onCaptureSetup: () => push((_) => CaptureSetupScreen(access: PlatformCaptureAccess())),
            onToggleTheme: onToggleTheme,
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
}

class _LoadError extends StatelessWidget {
  const _LoadError({super.key, required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(mainAxisSize: MainAxisSize.min, spacing: 16, children: [
              Text("PocketCap couldn't open your data.", style: Theme.of(context).textTheme.titleMedium),
              FilledButton(onPressed: onRetry, child: const Text('Try again')),
            ]),
          ),
        ),
      );
}
