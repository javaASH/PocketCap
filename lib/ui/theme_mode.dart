import 'package:flutter/material.dart';

/// The moon (shown in light) switches to dark; the sun (shown in dark) switches to light.
ThemeMode toggledThemeMode(Brightness current) => current == Brightness.dark ? ThemeMode.light : ThemeMode.dark;

/// Reads a saved choice; anything unknown follows the phone's setting.
ThemeMode themeModeFromName(String? name) =>
    ThemeMode.values.firstWhere((m) => m.name == name, orElse: () => ThemeMode.system);
