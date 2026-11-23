import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketcap/ui/ring_dial.dart';

void main() {
  group('ringFraction', () {
    test('share of today\'s cap still left', () => expect(ringFraction(left: 20800, cap: 42800), closeTo(0.486, 0.001)));
    test('nothing spent: full ring', () => expect(ringFraction(left: 42800, cap: 42800), 1.0));
    test('overspent: empty ring', () => expect(ringFraction(left: -5000, cap: 42800), 0.0));
    test('zero cap: empty ring, no division by zero', () => expect(ringFraction(left: 0, cap: 0), 0.0));
    test('never more than full', () => expect(ringFraction(left: 50000, cap: 42800), 1.0));
  });

  testWidgets('shows what is left and the cap; switches wording when over', (t) async {
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: RingDial(left: 20800, cap: 42800))));
    await t.pumpAndSettle();
    expect(find.text('LEFT TODAY'), findsOneWidget);
    expect(find.text('₹208'), findsOneWidget);
    expect(find.text('of ₹428 cap'), findsOneWidget);

    await t.pumpWidget(const MaterialApp(home: Scaffold(body: RingDial(left: -12000, cap: 42800))));
    await t.pumpAndSettle();
    expect(find.text('OVER BY'), findsOneWidget);
    expect(find.text('₹120'), findsOneWidget);
  });
}
