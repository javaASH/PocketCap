import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketcap/screens/add_spend_screen.dart';
import 'package:pocketcap/screens/plan_screen.dart';
import 'package:pocketcap/ui/theme.dart';

/// WCAG contrast ratio between two colours (1 = invisible, 21 = black on white).
double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  for (final brightness in Brightness.values) {
    final theme = buildTheme(brightness);
    final selectedBg = theme.chipTheme.selectedColor!;
    final unselectedBg = theme.chipTheme.backgroundColor!;

    Future<void> pump(WidgetTester t, Widget screen) async {
      t.view.physicalSize = const Size(800, 3000); // tall, so every chip is on screen
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(MaterialApp(theme: theme, home: screen));
    }

    // The colour actually painted: the innermost span that sets one.
    Color label(WidgetTester t, String text) {
      Color? color;
      t.renderObject<RenderParagraph>(find.text(text)).text.visitChildren((span) {
        color = span.style?.color ?? color;
        return true;
      });
      expect(color, isNotNull, reason: 'no text colour found for "$text"');
      return color!;
    }

    testWidgets('Plan screen: daily-cap chips stay readable when ticked and unticked ($brightness)', (t) async {
      await pump(t, PlanScreen(onSave: (_) async {}));
      // Coffee is ticked by default, Groceries is not.
      expect(contrast(label(t, '☕ Coffee'), selectedBg), greaterThanOrEqualTo(4.5), reason: 'ticked chip');
      expect(contrast(label(t, '🧺 Groceries'), unselectedBg), greaterThanOrEqualTo(4.5), reason: 'unticked chip');
    });

    testWidgets('Add spend screen: picked category stays readable ($brightness)', (t) async {
      await pump(t, AddSpendScreen(dailyCategories: const {'coffee', 'food'}, onSave: (_, _, _) async {}));
      await t.tap(find.byKey(const Key('cat-coffee')));
      await t.pumpAndSettle();
      expect(contrast(label(t, '☕ Coffee'), selectedBg), greaterThanOrEqualTo(4.5), reason: 'picked chip');
      expect(contrast(label(t, '🍛 Food'), unselectedBg), greaterThanOrEqualTo(4.5), reason: 'other chip');
    });
  }
}
