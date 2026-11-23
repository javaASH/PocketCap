import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketcap/screens/splash_screen.dart';
import 'package:pocketcap/ui/logo.dart';

void main() {
  testWidgets('start screen shows the logo, name and tagline', (t) async {
    await t.pumpWidget(const MaterialApp(home: SplashScreen()));
    await t.pumpAndSettle();
    expect(find.byType(PocketCapLogo), findsOneWidget);
    expect(find.text('PocketCap'), findsOneWidget);
    expect(find.text('Your daily spending cap'), findsOneWidget);
  });
}
