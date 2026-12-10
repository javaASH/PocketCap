import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocketcap/budget/budget_engine.dart';
import 'package:pocketcap/budget/budget_store.dart';
import 'package:pocketcap/budget/plan.dart';
import 'package:pocketcap/budget/spend.dart';
import 'package:pocketcap/capture/captured.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

DateTime d(int day) => DateTime.utc(2026, 11, day);

void main() {
  sqfliteFfiInit();
  late BudgetStore store;
  setUp(() async => store = await BudgetStore.open(path: inMemoryDatabasePath, factory: databaseFactoryFfi));
  tearDown(() => store.close());

  Future<int> capture(int paise, String? merchant, DateTime at, {String? category}) =>
      store.insertCaptured(amountPaise: paise, merchant: merchant, source: 'sms', capturedAt: at, category: category);

  test('untagged captures wait in the To-tag list, newest first', () async {
    await capture(18000, 'Third Wave Coffee', DateTime(2026, 11, 14, 9));
    await capture(24000, 'Uber', DateTime(2026, 11, 14, 18));
    await capture(6000, 'Chai Point', DateTime(2026, 11, 14, 10), category: 'coffee'); // tagged from the notification
    final toTag = await store.untaggedCaptured();
    expect(toTag.map((c) => c.merchant), ['Uber', 'Third Wave Coffee']);
    expect(toTag.first.amountPaise, 24000);
    expect(toTag.first.capturedAt, DateTime(2026, 11, 14, 18));
  });

  test('tagged-but-not-imported captures are ready to import; marking them removes them', () async {
    final id = await capture(6000, 'Chai Point', DateTime(2026, 11, 14, 10), category: 'coffee');
    expect((await store.taggedCaptured()).single.category, 'coffee');
    await store.markCaptured(id, CaptureStatus.imported);
    expect(await store.taggedCaptured(), isEmpty);
    expect(await store.untaggedCaptured(), isEmpty);
  });

  test('dismissed captures disappear from the To-tag list', () async {
    final id = await capture(500, 'Rahul', DateTime(2026, 11, 14, 11));
    await store.markCaptured(id, CaptureStatus.dismissed);
    expect(await store.untaggedCaptured(), isEmpty);
  });

  test('remembers the category for a merchant, ignoring case and spacing', () async {
    expect(await store.merchantCategory('Third Wave Coffee'), isNull);
    await store.rememberMerchant('Third Wave Coffee', 'coffee');
    expect(await store.merchantCategory('  third wave   coffee '), 'coffee');
    await store.rememberMerchant('THIRD WAVE COFFEE', 'food');
    expect(await store.merchantCategory('Third Wave Coffee'), 'food');
  });

  test('recent spends: newest first, one per amount+category+note, limited', () async {
    Spend s(int paise, String cat, String note, int hour) =>
        Spend(day: d(14), amountPaise: paise, category: cat, note: note, createdAt: DateTime(2026, 11, 14, hour));
    await store.addSpend(s(6000, 'coffee', 'Chai', 9));
    await store.addSpend(s(24000, 'commute', 'Cab', 10));
    await store.addSpend(s(6000, 'coffee', 'Chai', 11)); // repeat of the first
    await store.addSpend(s(32000, 'food', 'Swiggy', 12));
    final recent = await store.recentSpends(limit: 2);
    expect(recent.map((r) => r.note), ['Swiggy', 'Chai']);
  });

  test('upgrading a milestone-2 database keeps plan, state and spends, and adds the capture tables', () async {
    final dir = Directory.systemTemp.createTempSync('pocketcap');
    addTearDown(() => dir.deleteSync(recursive: true));
    final path = '${dir.path}/pocketcap.db';
    final settings = Settings(
      incomePaise: 3000000,
      percentages: presets[PlanKind.starter]!,
      fixedBillsPaise: 0,
      payDay: 1,
      dailyCategories: const {'coffee'},
    );
    final st = startPeriod(settings, d(1));
    // Exactly the v2 schema from milestone 2.
    final v2 = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 2,
        onCreate: (db, _) async {
          await db.execute('CREATE TABLE kv (key TEXT PRIMARY KEY, value TEXT NOT NULL)');
          await db.execute(
            'CREATE TABLE day_close (day TEXT PRIMARY KEY, cap INTEGER NOT NULL, spent INTEGER NOT NULL, '
            'next INTEGER NOT NULL, spread INTEGER NOT NULL)',
          );
          await db.execute('CREATE TABLE period_end (start TEXT PRIMARY KEY, end_day TEXT NOT NULL, leftover INTEGER NOT NULL)');
          await db.execute(
            'CREATE TABLE spend (id INTEGER PRIMARY KEY AUTOINCREMENT, day TEXT NOT NULL, '
            'amount_paise INTEGER NOT NULL CHECK (amount_paise > 0), category TEXT NOT NULL, '
            "note TEXT NOT NULL DEFAULT '', created_at TEXT NOT NULL)",
          );
          await db.insert('kv', {'key': 'settings', 'value': jsonEncode(settings.toJson())});
          await db.insert('kv', {'key': 'state', 'value': jsonEncode(st.toJson())});
          await db.insert('spend', {
            'day': d(1).toIso8601String(),
            'amount_paise': 18000,
            'category': 'coffee',
            'note': 'Cold brew',
            'created_at': DateTime(2026, 11, 1, 9).toIso8601String(),
          });
        },
      ),
    );
    await v2.close();

    final upgraded = await BudgetStore.open(path: path, factory: databaseFactoryFfi);
    addTearDown(upgraded.close);
    expect((await upgraded.loadSettings())?.incomePaise, 3000000);
    expect((await upgraded.loadState())?.cap, st.cap);
    expect((await upgraded.spendsBetween(d(1), d(2))).single.note, 'Cold brew');
    await upgraded.insertCaptured(amountPaise: 100, merchant: 'X', source: 'sms', capturedAt: DateTime(2026, 11, 1));
    expect(await upgraded.untaggedCaptured(), hasLength(1));
  });
}
