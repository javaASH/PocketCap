import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketcap/screens/add_spend_screen.dart';

void main() {
  (int, String, String)? saved;

  Future<void> pump(WidgetTester t) async {
    saved = null;
    t.view.physicalSize = const Size(800, 2000);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      MaterialApp(
        home: AddSpendScreen(
          dailyCategories: const {'coffee', 'food', 'commute'},
          onSave: (amount, cat, note) async => saved = (amount, cat, note),
        ),
      ),
    );
  }

  testWidgets('saves amount in paise, category and trimmed note', (t) async {
    await pump(t);
    await t.enterText(find.byKey(const Key('amount')), '250.5');
    await t.tap(find.byKey(const Key('cat-food')));
    await t.enterText(find.byKey(const Key('note')), '  Lunch with team  ');
    await t.tap(find.byKey(const Key('save')));
    await t.pump();
    expect(saved, (25050, 'food', 'Lunch with team'));
  });

  for (final bad in ['', '0', 'abc']) {
    testWidgets('blocks amount "$bad"', (t) async {
      await pump(t);
      await t.enterText(find.byKey(const Key('amount')), bad);
      await t.tap(find.byKey(const Key('cat-coffee')));
      await t.tap(find.byKey(const Key('save')));
      await t.pump();
      expect(find.text('Enter an amount above ₹0.'), findsOneWidget);
      expect(saved, isNull);
    });
  }

  testWidgets('asks what it was when no category is picked', (t) async {
    await pump(t);
    await t.enterText(find.byKey(const Key('amount')), '100');
    await t.tap(find.byKey(const Key('save')));
    await t.pump();
    expect(find.text('Pick what it was.'), findsOneWidget);
    expect(saved, isNull);
  });

  testWidgets('shows monthly-needs categories separately', (t) async {
    await pump(t);
    expect(find.text("Monthly needs (don't use the daily cap)"), findsOneWidget);
    expect(find.byKey(const Key('cat-groceries')), findsOneWidget);
  });
}
