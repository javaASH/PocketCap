import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketcap/budget/budget_controller.dart';
import 'package:pocketcap/budget/budget_engine.dart';
import 'package:pocketcap/budget/budget_store.dart';
import 'package:pocketcap/budget/plan.dart';
import 'package:pocketcap/screens/today_screen.dart';
import 'package:pocketcap/ui/theme.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

// Widget tests run on a fake clock; real SQLite work must go through tester.runAsync or it never finishes.
void main() {
  sqfliteFfiInit();
  late BudgetStore store;
  late BudgetController c;

  setUp(() async {
    store = await BudgetStore.open(path: inMemoryDatabasePath, factory: databaseFactoryFfi);
    c = BudgetController(store, now: () => DateTime(2026, 11, 1, 12));
    await c.load();
    await c.saveSettings(Settings(
      incomePaise: 3000000,
      percentages: presets[PlanKind.starter]!,
      fixedBillsPaise: 0,
      payDay: 1,
      dailyCategories: const {'coffee', 'commute'},
    ));
  });
  tearDown(() => store.close());

  Future<void> pump(WidgetTester t) async {
    t.view.physicalSize = const Size(1080, 3000);
    t.view.devicePixelRatio = 2.6;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(MaterialApp(
      theme: buildTheme(Brightness.light),
      home: TodayScreen(
        c: c,
        onAddSpend: () {},
        onDayEnd: () {},
        onEditPlan: () {},
        onCaptureSetup: () {},
        onToggleTheme: (_) {},
      ),
    ));
    await t.pumpAndSettle();
  }

  Future<void> arrives(WidgetTester t, int paise, String merchant) => t.runAsync(() async {
        await store.insertCaptured(amountPaise: paise, merchant: merchant, source: 'sms', capturedAt: DateTime(2026, 11, 1, 10, 24));
        await c.refresh();
      });

  /// Taps something that writes to the database, lets the write finish, then redraws.
  Future<void> tapAndSave(WidgetTester t, Finder f) async {
    await t.tap(f);
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await t.pumpAndSettle();
  }

  testWidgets('no To-tag card when nothing is waiting', (t) async {
    await pump(t);
    expect(find.text('To tag'), findsNothing);
  });

  testWidgets('a caught payment waits in To tag; one tap on a category makes it a spend', (t) async {
    await arrives(t, 24000, 'Uber');
    await pump(t);
    expect(find.text('To tag'), findsOneWidget);
    expect(find.text('Uber'), findsOneWidget);

    await t.tap(find.text('Uber'));
    await t.pumpAndSettle();
    expect(find.text('What was it?'), findsOneWidget);
    await tapAndSave(t, find.byKey(const Key('tag-commute')));

    expect(find.text('To tag'), findsNothing);
    expect(c.todaySpends.single.category, 'commute');
    expect(c.leftToday, 6000); // ₹300 cap - ₹240
  });

  testWidgets('the merchant\'s usual category is pre-selected', (t) async {
    await t.runAsync(() => store.rememberMerchant('Uber', 'commute'));
    await arrives(t, 15000, 'UBER');
    await pump(t);
    await t.tap(find.text('UBER'));
    await t.pumpAndSettle();
    expect(t.widget<ChoiceChip>(find.byKey(const Key('tag-commute'))).selected, isTrue);
    expect(t.widget<ChoiceChip>(find.byKey(const Key('tag-coffee'))).selected, isFalse);
  });

  testWidgets('"Not a spend" removes it without counting', (t) async {
    await arrives(t, 50000, 'Rahul');
    await pump(t);
    await t.tap(find.text('Rahul'));
    await t.pumpAndSettle();
    await tapAndSave(t, find.text('Not a spend'));
    expect(find.text('To tag'), findsNothing);
    expect(c.todaySpends, isEmpty);
  });
}
