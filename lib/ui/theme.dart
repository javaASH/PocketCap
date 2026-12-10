import 'package:flutter/material.dart';

/// PocketCap brand colours (same as the web prototype).
abstract final class Brand {
  static const navy = Color(0xFF14213D);
  static const navyDeep = Color(0xFF0D1322);
  static const marigold = Color(0xFFF2A900);
  static const cream = Color(0xFFFFF4D6);
  static const good = Color(0xFF18805A);
}

// The bundled fonts are variable fonts, so weight is set through the 'wght' axis too.
TextStyle _font(String family, FontWeight w) =>
    TextStyle(fontFamily: family, fontWeight: w, fontVariations: [FontVariation('wght', w.value.toDouble())]);

TextTheme _text(Color ink, Color muted) {
  final display = _font('Bricolage', FontWeight.w800);
  final heading = _font('Bricolage', FontWeight.w700);
  final body = _font('Figtree', FontWeight.w400);
  final strong = _font('Figtree', FontWeight.w600);
  return TextTheme(
    displayLarge: display.copyWith(fontSize: 56, height: 1, letterSpacing: -1.5, color: ink),
    displayMedium: display.copyWith(fontSize: 44, height: 1, letterSpacing: -1, color: ink),
    displaySmall: display.copyWith(fontSize: 34, height: 1.05, letterSpacing: -0.6, color: ink),
    headlineSmall: heading.copyWith(fontSize: 24, color: ink),
    titleLarge: heading.copyWith(fontSize: 20, color: ink),
    titleMedium: strong.copyWith(fontSize: 16, color: ink),
    titleSmall: strong.copyWith(fontSize: 14, color: ink),
    bodyLarge: body.copyWith(fontSize: 16, height: 1.45, color: ink),
    bodyMedium: body.copyWith(fontSize: 14, height: 1.45, color: ink),
    bodySmall: body.copyWith(fontSize: 12.5, height: 1.4, color: muted),
    labelLarge: strong.copyWith(fontSize: 15),
    labelMedium: strong.copyWith(fontSize: 12, letterSpacing: 1.1, color: muted),
    labelSmall: strong.copyWith(fontSize: 11, letterSpacing: 0.8, color: muted),
  );
}

/// Chip label style. Chips don't take a selected-state colour from the theme, so each chip passes
/// this; without it a selected label is the same colour as its fill and disappears.
TextStyle? chipLabelStyle(BuildContext context, {required bool selected}) =>
    selected ? Theme.of(context).chipTheme.labelStyle?.copyWith(color: Brand.navy) : null;

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final ink = dark ? const Color(0xFFE8EDF7) : Brand.navy;
  final muted = dark ? const Color(0xFF95A3BF) : const Color(0xFF586783);
  // Light: sky blue page with white cards. Dark: deep navy.
  final bg = dark ? Brand.navyDeep : const Color(0xFFE6F4FC);
  final surface = dark ? const Color(0xFF161F35) : Colors.white;
  final line = dark ? const Color(0xFF27324C) : const Color(0xFFCDE3F1);
  final tint = dark ? const Color(0xFF212C47) : const Color(0xFFD4EBF8); // chips, ring track, icon circles
  final accent = dark ? const Color(0xFFF5B82E) : Brand.marigold;

  final scheme = ColorScheme.fromSeed(seedColor: Brand.marigold, brightness: brightness).copyWith(
    primary: accent,
    onPrimary: Brand.navy,
    secondary: ink,
    onSecondary: surface,
    secondaryContainer: tint,
    onSecondaryContainer: ink,
    surface: surface,
    onSurface: ink,
    onSurfaceVariant: muted,
    surfaceContainerHighest: tint,
    outline: line,
    outlineVariant: line,
    error: dark ? const Color(0xFFF06B59) : const Color(0xFFC23B2B),
    errorContainer: dark ? const Color(0xFF4A1E1A) : const Color(0xFFFBE3DF),
  );
  final text = _text(ink, muted);
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));

  return ThemeData(
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: bg,
    fontFamily: 'Figtree',
    textTheme: text,
    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      foregroundColor: ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: text.titleLarge,
    ),
    cardTheme: CardThemeData(
      color: surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: line),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: accent,
        foregroundColor: Brand.navy,
        minimumSize: const Size.fromHeight(52),
        shape: shape,
        textStyle: text.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ink,
        side: BorderSide(color: line),
        shape: shape,
        minimumSize: const Size.fromHeight(48),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: accent,
      foregroundColor: Brand.navy,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      extendedTextStyle: text.labelLarge,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: scheme.secondaryContainer,
      // Selected chips are marigold with navy text in both themes (see chipLabelStyle).
      selectedColor: accent,
      labelStyle: text.bodyMedium,
      checkmarkColor: Brand.navy,
      side: BorderSide.none,
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: accent, width: 2),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: accent, linearTrackColor: scheme.secondaryContainer),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: ink,
      contentTextStyle: text.bodyMedium?.copyWith(color: surface),
      actionTextColor: accent,
      shape: shape,
    ),
    dividerTheme: DividerThemeData(color: line, space: 1),
    drawerTheme: DrawerThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      width: 304,
      endShape: const RoundedRectangleBorder(borderRadius: BorderRadius.horizontal(left: Radius.circular(28))),
    ),
  );
}
