import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketcap/budget/spend.dart';
import 'package:pocketcap/screens/add_spend_screen.dart';

void main() {
  testWidgets('tapping a recent spend fills it in; Add spend saves it', (t) async {
    (int, String, String)? saved;
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      MaterialApp(
        home: AddSpendScreen(
          dailyCategories: const {'coffee', 'food'},
          recent: [
            Spend(day: DateTime.utc(2026, 11, 1), amountPaise: 6000, category: 'coffee', note: 'Chai', createdAt: DateTime(2026, 11, 1, 9)),
          ],
          onSave: (amount, cat, note) async => saved = (amount, cat, note),
        ),
      ),
    );

    expect(find.text('Repeat a recent spend'), findsOneWidget);
    await t.tap(find.text('☕ ₹60 Chai'));
    await t.pump();
    expect(t.widget<TextField>(find.byKey(const Key('amount'))).controller!.text, '60');
    expect(t.widget<ChoiceChip>(find.byKey(const Key('cat-coffee'))).selected, isTrue);

    await t.tap(find.byKey(const Key('save')));
    await t.pump();
    expect(saved, (6000, 'coffee', 'Chai'));
  });

  testWidgets('no repeat section when there are no recent spends', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: AddSpendScreen(dailyCategories: const {'coffee'}, onSave: (_, _, _) async {}),
      ),
    );
    expect(find.text('Repeat a recent spend'), findsNothing);
  });
}
