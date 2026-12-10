import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocketcap/budget/budget_engine.dart';
import 'package:pocketcap/budget/budget_store.dart';
import 'package:pocketcap/budget/plan.dart';
import 'package:pocketcap/budget/spend.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

DateTime d(int day) => DateTime.utc(2026, 11, day);

final settings = Settings(
  incomePaise: 3000000,
  percentages: presets[PlanKind.starter]!,
  fixedBillsPaise: 1200000,
  payDay: 1,
  dailyCategories: const {'coffee'},
);

void main() {
  sqfliteFfiInit();
  late BudgetStore store;

  setUp(() async => store = await BudgetStore.open(path: inMemoryDatabasePath, factory: databaseFactoryFfi));
  tearDown(() => store.close());

  test('adds spends and reads them back by day, oldest first', () async {
    final a = await store.addSpend(
      Spend(day: d(1), amountPaise: 18000, category: 'coffee', note: 'Cold brew', createdAt: DateTime(2026, 11, 1, 9)),
    );
    await store.addSpend(Spend(day: d(1), amountPaise: 24000, category: 'commute', createdAt: DateTime(2026, 11, 1, 18)));
    await store.addSpend(Spend(day: d(2), amountPaise: 5000, category: 'coffee', createdAt: DateTime(2026, 11, 2, 9)));
    expect(a.id, isNotNull);
    final day1 = await store.spendsBetween(d(1), d(2));
    expect(day1.map((x) => x.amountPaise), [18000, 24000]);
    expect(day1.first.note, 'Cold brew');
    expect(await store.spendsBetween(d(1), d(3)), hasLength(3));
  });

  test('delete removes a spend; restore puts it back with the same id', () async {
    final a = await store.addSpend(Spend(day: d(1), amountPaise: 18000, category: 'coffee', createdAt: DateTime(2026, 11, 1, 9)));
    await store.deleteSpend(a.id!);
    expect(await store.spendsBetween(d(1), d(2)), isEmpty);
    await store.restoreSpend(a);
    expect((await store.spendsBetween(d(1), d(2))).single.id, a.id);
  });

  test('remembers the chosen theme', () async {
    expect(await store.loadThemeMode(), isNull);
    await store.saveThemeMode('dark');
    expect(await store.loadThemeMode(), 'dark');
    await store.saveThemeMode('light');
    expect(await store.loadThemeMode(), 'light');
  });

  test('last closed day is the most recent one', () async {
    final st = startPeriod(settings, d(1));
    await store.save(settings, st, [
      ClosedDay(day: d(1), cap: 30000, spent: 22000, next: 38000, spread: 0),
      ClosedDay(day: d(2), cap: 38000, spent: 50000, next: 18000, spread: 0),
    ], const []);
    expect((await store.lastClosed())?.day, d(2));
    expect((await store.lastClosed())?.spent, 50000);
  });

  test('upgrading a milestone-1 database keeps the saved plan and adds spends', () async {
    final dir = Directory.systemTemp.createTempSync('pocketcap');
    addTearDown(() => dir.deleteSync(recursive: true));
    final path = '${dir.path}/pocketcap.db';
    final st = startPeriod(settings, d(1));
    // Exactly the v1 schema from milestone 1.
    final v1 = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          await db.execute('CREATE TABLE kv (key TEXT PRIMARY KEY, value TEXT NOT NULL)');
          await db.execute(
            'CREATE TABLE day_close (day TEXT PRIMARY KEY, cap INTEGER NOT NULL, spent INTEGER NOT NULL, '
            'next INTEGER NOT NULL, spread INTEGER NOT NULL)',
          );
          await db.execute('CREATE TABLE period_end (start TEXT PRIMARY KEY, end_day TEXT NOT NULL, leftover INTEGER NOT NULL)');
          await db.insert('kv', {'key': 'settings', 'value': jsonEncode(settings.toJson())});
          await db.insert('kv', {'key': 'state', 'value': jsonEncode(st.toJson())});
        },
      ),
    );
    await v1.close();

    final upgraded = await BudgetStore.open(path: path, factory: databaseFactoryFfi);
    addTearDown(upgraded.close);
    expect((await upgraded.loadSettings())?.incomePaise, 3000000);
    expect((await upgraded.loadState())?.cap, st.cap);
    await upgraded.addSpend(Spend(day: d(1), amountPaise: 100, category: 'coffee', createdAt: DateTime(2026, 11, 1)));
    expect(await upgraded.spendsBetween(d(1), d(2)), hasLength(1));
  });
}
