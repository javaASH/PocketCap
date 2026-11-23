import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketcap/ui/theme_mode.dart';

void main() {
  test('moon (in light) switches to dark; sun (in dark) switches to light', () {
    expect(toggledThemeMode(Brightness.light), ThemeMode.dark);
    expect(toggledThemeMode(Brightness.dark), ThemeMode.light);
  });

  test('saved names round-trip; unknown or missing falls back to the phone setting', () {
    for (final m in ThemeMode.values) {
      expect(themeModeFromName(m.name), m);
    }
    expect(themeModeFromName(null), ThemeMode.system);
    expect(themeModeFromName('purple'), ThemeMode.system);
  });
}
