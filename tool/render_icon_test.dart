// Draws the PocketCap logo to PNGs for the app icon. Not part of the test suite (lives in tool/).
// Run: tool/docker_test.ps1 -Icons
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketcap/ui/logo.dart';
import 'package:pocketcap/ui/theme.dart';

Future<void> _png(String path, {Color? background, required double logoScale}) async {
  const px = 1024;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  if (background != null) canvas.drawRect(const Rect.fromLTWH(0, 0, 1024, 1024), Paint()..color = background);
  final logo = px * logoScale;
  canvas.translate((px - logo) / 2, (px - logo) / 2);
  const LogoPainter(pocket: Brand.marigold, coin: Brand.cream, stitch: Brand.navy).paint(canvas, Size.square(logo));
  final image = await recorder.endRecording().toImage(px, px);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes!.buffer.asUint8List());
}

void main() {
  testWidgets('render app icon PNGs', (tester) async {
    final out = Platform.environment['ICON_OUT'] ?? 'assets/icon';
    await tester.runAsync(() async {
      await _png('$out/icon.png', background: Brand.navy, logoScale: 0.86); // legacy square icon
      await _png('$out/foreground.png', logoScale: 0.6); // adaptive icon: stays inside the safe zone
    });
    expect(File('$out/icon.png').existsSync(), isTrue);
    expect(File('$out/foreground.png').existsSync(), isTrue);
  });
}
