import 'package:flutter_test/flutter_test.dart';
import 'package:pocketcap/budget/budget_controller.dart';
import 'package:pocketcap/budget/budget_engine.dart';
import 'package:pocketcap/budget/budget_store.dart';
import 'package:pocketcap/budget/plan.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final settings = Settings(
  incomePaise: 3000000, // lifestyle ₹9,000; November: ₹300/day
  percentages: presets[PlanKind.starter]!,
  fixedBillsPaise: 0,
  payDay: 1,
  dailyCategories: const {'coffee', 'food'},
);

void main() {
  sqfliteFfiInit();
  late BudgetStore store;
  late DateTime clock;
  late BudgetController c;

  setUp(() async {
    store = await BudgetStore.open(path: inMemoryDatabasePath, factory: databaseFactoryFfi);
    clock = DateTime(2026, 11, 1, 9);
    c = BudgetController(store, now: () => clock);
    await c.load();
    await c.saveSettings(settings);
  });
  tearDown(() => store.close());

  // What the Kotlin side does when a payment arrives (optionally tagged from the notification).
  Future<int> arrives(int paise, String merchant, DateTime at, {String? category}) =>
      store.insertCaptured(amountPaise: paise, merchant: merchant, source: 'sms', capturedAt: at, category: category);

  test('a payment tagged from the notification becomes a spend when the app opens', () async {
    await arrives(18000, 'Third Wave Coffee', DateTime(2026, 11, 1, 10), category: 'coffee');
    clock = DateTime(2026, 11, 1, 11);
    await c.refresh();
    expect(c.todaySpends.single.note, 'Third Wave Coffee');
    expect(c.leftToday, 12000);
    expect(c.toTag, isEmpty);
    await c.refresh(); // importing twice never doubles it
    expect(c.todaySpends, hasLength(1));
  });

  test('tagged payments from a past day are imported before that day closes', () async {
    await arrives(22000, 'Chai Point', DateTime(2026, 11, 1, 20), category: 'coffee');
    clock = DateTime(2026, 11, 2, 9); // app not opened since; day 1 closes now
    await c.refresh();
    expect(c.lastNight?.spent, 22000);
    expect(c.state!.cap, 38000); // ₹80 carried
  });

  test('untagged payments wait in the To-tag list; tagging makes a spend and remembers the merchant', () async {
    await arrives(24000, 'Uber', DateTime(2026, 11, 1, 10));
    await c.refresh();
    expect(c.toTag.single.merchant, 'Uber');
    expect(c.leftToday, 30000); // not counted until tagged

    await c.tagCaptured(c.toTag.single, 'food');
    expect(c.toTag, isEmpty);
    expect(c.todaySpends.single.category, 'food');
    expect(c.leftToday, 6000);

    await arrives(15000, 'UBER', DateTime(2026, 11, 1, 12));
    await c.refresh();
    expect(await c.suggestedCategory(c.toTag.single), 'food');
  });

  test('dismissing removes a payment without making a spend', () async {
    await arrives(50000, 'Rahul', DateTime(2026, 11, 1, 10));
    await c.refresh();
    await c.dismissCaptured(c.toTag.single);
    expect(c.toTag, isEmpty);
    expect(c.todaySpends, isEmpty);
  });

  test('tagging a payment from an already-closed day puts it on today', () async {
    await arrives(10000, 'Late night snack', DateTime(2026, 11, 1, 23, 50));
    clock = DateTime(2026, 11, 2, 0, 10);
    await c.refresh(); // day 1 closes with the payment still untagged
    await c.tagCaptured(c.toTag.single, 'food');
    expect(c.todaySpends.single.day, DateTime.utc(2026, 11, 2));
  });

  test('recent spends power one-tap repeat', () async {
    await c.addSpend(amountPaise: 6000, category: 'coffee', note: 'Chai');
    await c.addSpend(amountPaise: 32000, category: 'food', note: 'Swiggy');
    await c.addSpend(amountPaise: 6000, category: 'coffee', note: 'Chai');
    final recent = await c.recentSpends();
    expect(recent.map((s) => s.note), ['Chai', 'Swiggy']);
  });
}
