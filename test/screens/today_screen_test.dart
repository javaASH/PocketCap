import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketcap/budget/budget_controller.dart';
import 'package:pocketcap/budget/budget_engine.dart';
import 'package:pocketcap/budget/budget_store.dart';
import 'package:pocketcap/budget/plan.dart';
import 'package:pocketcap/screens/today_screen.dart';
import 'package:pocketcap/ui/theme.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  late BudgetStore store;
  late BudgetController c;
  late List<String> calls;

  setUp(() async {
    store = await BudgetStore.open(path: inMemoryDatabasePath, factory: databaseFactoryFfi);
    c = BudgetController(store, now: () => DateTime(2026, 11, 1, 9));
    await c.load();
    await c.saveSettings(
      Settings(
        incomePaise: 3000000,
        percentages: presets[PlanKind.starter]!,
        fixedBillsPaise: 1200000,
        payDay: 1,
        dailyCategories: const {'coffee'},
      ),
    );
    calls = [];
  });
  tearDown(() => store.close());

  Future<void> pump(WidgetTester t, Brightness b) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 2.6;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      MaterialApp(
        theme: buildTheme(b),
        home: TodayScreen(
          c: c,
          onAddSpend: () => calls.add('add'),
          onDayEnd: () => calls.add('dayEnd'),
          onEditPlan: () => calls.add('plan'),
          onToggleTheme: (current) => calls.add('theme:${current.name}'),
          onCaptureSetup: () => calls.add('capture'),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('light theme shows a moon that asks to switch to dark', (t) async {
    await pump(t, Brightness.light);
    expect(find.byIcon(Icons.dark_mode_outlined), findsOneWidget);
    await t.tap(find.byTooltip('Switch to dark theme'));
    expect(calls, ['theme:light']);
  });

  testWidgets('dark theme shows a sun that asks to switch to light', (t) async {
    await pump(t, Brightness.dark);
    expect(find.byIcon(Icons.light_mode_outlined), findsOneWidget);
    await t.tap(find.byTooltip('Switch to light theme'));
    expect(calls, ['theme:dark']);
  });

  testWidgets('menu opens a side panel from the right with the app name, Your plan and Day end', (t) async {
    await pump(t, Brightness.light);
    expect(find.byIcon(Icons.tune), findsNothing); // plan moved into the menu
    await t.tap(find.byTooltip('Menu'));
    await t.pumpAndSettle();

    final drawer = find.byType(Drawer);
    expect(drawer, findsOneWidget);
    expect(t.getRect(drawer).right, t.view.physicalSize.width / t.view.devicePixelRatio); // docked on the right
    expect(find.descendant(of: drawer, matching: find.text('PocketCap')), findsOneWidget);

    await t.tap(find.text('Your plan'));
    await t.pumpAndSettle();
    expect(calls, ['plan']);
    expect(find.byType(Drawer), findsNothing); // panel closes

    await t.tap(find.byTooltip('Menu'));
    await t.pumpAndSettle();
    await t.tap(find.text('Day end summary'));
    await t.pumpAndSettle();
    expect(calls, ['plan', 'dayEnd']);
  });
}
