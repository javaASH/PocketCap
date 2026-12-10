import 'package:flutter_test/flutter_test.dart';
import 'package:pocketcap/budget/budget_controller.dart';
import 'package:pocketcap/budget/budget_engine.dart';
import 'package:pocketcap/budget/budget_store.dart';
import 'package:pocketcap/budget/plan.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  late BudgetStore store;
  setUp(() async => store = await BudgetStore.open(path: inMemoryDatabasePath, factory: databaseFactoryFfi));
  tearDown(() => store.close());

  test('the first-launch tracking screen is shown once, and remembered', () async {
    var c = BudgetController(store, now: () => DateTime(2026, 11, 1, 9));
    await c.load();
    await c.saveSettings(
      Settings(
        incomePaise: 3000000,
        percentages: presets[PlanKind.starter]!,
        fixedBillsPaise: 0,
        payDay: 1,
        dailyCategories: const {'coffee'},
      ),
    );
    expect(c.captureIntroSeen, isFalse);

    await c.finishCaptureIntro();
    expect(c.captureIntroSeen, isTrue);

    c = BudgetController(store, now: () => DateTime(2026, 11, 2, 9)); // app reopened
    await c.load();
    expect(c.captureIntroSeen, isTrue);
  });
}
