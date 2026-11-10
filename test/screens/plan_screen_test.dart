import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketcap/budget/budget_engine.dart';
import 'package:pocketcap/budget/plan.dart';
import 'package:pocketcap/screens/plan_screen.dart';

void main() {
  Settings? saved;

  Future<void> pump(WidgetTester t) async {
    saved = null;
    t.view.physicalSize = const Size(800, 3000); // tall, so the whole form is on screen
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(MaterialApp(
      home: PlanScreen(
        now: () => DateTime(2026, 11, 1),
        onSave: (s) async => saved = s,
      ),
    ));
  }

  testWidgets('Starter on ₹30,000 previews ₹9,000 lifestyle and a ₹300 daily cap, then saves', (t) async {
    await pump(t);
    await t.enterText(find.byKey(const Key('income')), '30000');
    await t.pump();
    expect(find.text('₹9,000'), findsOneWidget);
    expect(find.textContaining('₹300 a day'), findsOneWidget);

    await t.tap(find.byKey(const Key('save')));
    await t.pump();
    expect(saved?.incomePaise, 3000000);
    expect(saved?.percentages, presets[PlanKind.starter]);
  });

  testWidgets('custom split that adds up to 90% is blocked with a message', (t) async {
    await pump(t);
    await t.enterText(find.byKey(const Key('income')), '30000');
    await t.tap(find.byKey(const Key('plan-custom')));
    await t.pump();
    await t.enterText(find.byKey(const Key('pct-savings')), '10'); // 50 + 30 + 10 = 90
    await t.pump();
    expect(find.textContaining('add up to 90%'), findsOneWidget);

    await t.tap(find.byKey(const Key('save')));
    await t.pump();
    expect(saved, isNull);
  });

  testWidgets('warns when fixed bills are more than the needs budget', (t) async {
    await pump(t);
    await t.enterText(find.byKey(const Key('income')), '30000');
    await t.enterText(find.byKey(const Key('fixed')), '20000');
    await t.pump();
    expect(find.textContaining('more than your needs budget'), findsOneWidget);
  });

  testWidgets('missing salary is blocked', (t) async {
    await pump(t);
    await t.tap(find.byKey(const Key('save')));
    await t.pump();
    expect(find.text('Enter your monthly take-home salary.'), findsOneWidget);
    expect(saved, isNull);
  });
}
