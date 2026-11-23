import 'package:flutter_test/flutter_test.dart';
import 'package:pocketcap/budget/budget_controller.dart';
import 'package:pocketcap/budget/budget_engine.dart';
import 'package:pocketcap/budget/budget_store.dart';
import 'package:pocketcap/budget/day_summary.dart';
import 'package:pocketcap/budget/plan.dart';
import 'package:pocketcap/notifications/day_end_notifier.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class FakeScheduler implements DayEndScheduler {
  DateTime? at;
  DaySummary? summary;
  int calls = 0;
  @override
  Future<void> scheduleAt(DateTime localTime, DaySummary s) async {
    at = localTime;
    summary = s;
    calls++;
  }

  DaySummary? shownNow;
  @override
  Future<void> showNow(DaySummary s) async => shownNow = s;
}

final settings = Settings(
  incomePaise: 3000000, // lifestyle ₹9,000; November has 30 days -> ₹300/day
  percentages: presets[PlanKind.starter]!,
  fixedBillsPaise: 1200000,
  payDay: 1,
  dailyCategories: const {'coffee', 'commute'},
);

void main() {
  sqfliteFfiInit();
  late BudgetStore store;
  late FakeScheduler scheduler;
  late DateTime clock;
  late BudgetController c;

  setUp(() async {
    store = await BudgetStore.open(path: inMemoryDatabasePath, factory: databaseFactoryFfi);
    scheduler = FakeScheduler();
    clock = DateTime(2026, 11, 1, 9);
    c = BudgetController(store, scheduler: scheduler, now: () => clock);
    await c.load();
    await c.saveSettings(settings);
  });
  tearDown(() => store.close());

  test('a daily spend lowers what is left today; a needs spend does not', () async {
    expect(c.leftToday, 30000);
    await c.addSpend(amountPaise: 18000, category: 'coffee', note: 'Cold brew');
    expect(c.leftToday, 12000);
    await c.addSpend(amountPaise: 50000, category: 'groceries');
    expect(c.leftToday, 12000);
    expect(c.needsSpentThisPeriod, 50000);
    expect(c.todaySpends, hasLength(2));
  });

  test('closing a day uses the real spends', () async {
    await c.addSpend(amountPaise: 22000, category: 'coffee');
    clock = DateTime(2026, 11, 2, 9);
    await c.refresh();
    expect(c.state!.cap, 38000); // ₹80 carried
    expect(c.lastNight?.spent, 22000);
    expect(c.todaySpends, isEmpty);
  });

  test('adding a spend reschedules tonight\'s 10 pm summary with fresh numbers', () async {
    final before = scheduler.calls;
    await c.addSpend(amountPaise: 22000, category: 'coffee');
    expect(scheduler.calls, before + 1);
    expect(scheduler.at, DateTime(2026, 11, 1, 22));
    expect(scheduler.summary?.title, 'Nice! You spent ₹220 of ₹300');
  });

  test('after 10 pm, schedules tomorrow\'s summary assuming nothing is logged yet', () async {
    await c.addSpend(amountPaise: 22000, category: 'coffee');
    clock = DateTime(2026, 11, 1, 22, 30);
    await c.refresh();
    expect(scheduler.at, DateTime(2026, 11, 2, 22));
    expect(scheduler.summary?.title, 'No spends logged today');
    // 2 Nov's cap is ₹380 (₹80 carried); if nothing is spent, 3 Nov gets ₹300 + ₹380.
    expect(scheduler.summary?.body, contains("Tomorrow's cap: ₹680"));
  });

  test('test notification shows now and leaves the 10 pm one scheduled', () async {
    await c.addSpend(amountPaise: 22000, category: 'coffee');
    final calls = scheduler.calls;
    await c.sendTestNotification();
    expect(scheduler.shownNow?.title, 'Nice! You spent ₹220 of ₹300');
    expect(scheduler.calls, calls); // the 10 pm schedule was not replaced
    expect(scheduler.at, DateTime(2026, 11, 1, 22));
  });

  test('delete and undo', () async {
    final s = await c.addSpend(amountPaise: 18000, category: 'coffee');
    await c.deleteSpend(s);
    expect(c.leftToday, 30000);
    await c.restoreSpend(s);
    expect(c.leftToday, 12000);
  });

  test('a spend added after midnight goes to the new day', () async {
    clock = DateTime(2026, 11, 2, 0, 5);
    await c.addSpend(amountPaise: 10000, category: 'coffee');
    expect(c.state!.day, DateTime.utc(2026, 11, 2));
    expect(c.todaySpends.single.day, DateTime.utc(2026, 11, 2));
  });

  test('rejects a zero or negative amount', () async {
    expect(() => c.addSpend(amountPaise: 0, category: 'coffee'), throwsArgumentError);
  });
}
