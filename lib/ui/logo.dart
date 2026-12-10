import 'package:flutter/material.dart';

import 'theme.dart';

/// The PocketCap mark: a coin dropping into a pocket. Drawn in code so it stays sharp at any size.
class PocketCapLogo extends StatelessWidget {
  const PocketCapLogo({super.key, this.size = 96, this.pocket = Brand.marigold, this.coin = Brand.cream, this.stitch = Brand.navy});

  final double size;
  final Color pocket;
  final Color coin;
  final Color stitch;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'PocketCap logo',
    child: CustomPaint(
      size: Size.square(size),
      painter: LogoPainter(pocket: pocket, coin: coin, stitch: stitch),
    ),
  );
}

class LogoPainter extends CustomPainter {
  const LogoPainter({required this.pocket, required this.coin, required this.stitch});
  final Color pocket;
  final Color coin;
  final Color stitch;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    Offset p(double x, double y) => Offset(x * s, y * s);

    // Coin, half inside the pocket.
    canvas.drawCircle(p(0.5, 0.35), 0.17 * s, Paint()..color = coin);
    canvas.drawCircle(
      p(0.5, 0.35),
      0.105 * s,
      Paint()
        ..color = pocket
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.03 * s,
    );

    // Pocket: straight top, tapering sides, soft point at the bottom.
    final body = Path()
      ..moveTo(0.18 * s, 0.42 * s)
      ..lineTo(0.82 * s, 0.42 * s)
      ..lineTo(0.78 * s, 0.70 * s)
      ..quadraticBezierTo(0.5 * s, 0.92 * s, 0.22 * s, 0.70 * s)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..color = pocket
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      body,
      Paint()
        ..color = pocket
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.05 * s,
    );

    // Stitching under the pocket's top edge.
    final dash = Paint()
      ..color = stitch.withValues(alpha: 0.55)
      ..strokeWidth = 0.022 * s
      ..strokeCap = StrokeCap.round;
    for (var x = 0.27; x < 0.73; x += 0.075) {
      canvas.drawLine(p(x, 0.5), p(x + 0.035, 0.5), dash);
    }
  }

  @override
  bool shouldRepaint(LogoPainter old) => old.pocket != pocket || old.coin != coin || old.stitch != stitch;
}
