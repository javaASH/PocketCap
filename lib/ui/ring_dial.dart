import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../budget/money.dart';

/// Share of today's cap still left, 0..1. Overspent or no cap is an empty ring.
double ringFraction({required int left, required int cap}) => cap <= 0 ? 0 : (left / cap).clamp(0.0, 1.0);

/// Big ring showing how much of today's cap is left. Animates when the number changes.
class RingDial extends StatelessWidget {
  const RingDial({super.key, required this.left, required this.cap, this.size = 248});

  final int left;
  final int cap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final over = left < 0;
    final color = over ? theme.colorScheme.error : theme.colorScheme.primary;

    return Semantics(
      label: over ? 'Over today\'s cap by ${formatInr(-left)}' : '${formatInr(left)} left of today\'s ${formatInr(cap)} cap',
      child: TweenAnimationBuilder<double>(
        tween: Tween(
          end: ringFraction(left: left, cap: cap),
        ),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) => CustomPaint(
          size: Size.square(size),
          painter: _RingPainter(value: value, color: color, track: theme.colorScheme.secondaryContainer),
          child: SizedBox.square(
            dimension: size,
            child: ExcludeSemantics(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 4,
                children: [
                  Text(over ? 'OVER BY' : 'LEFT TODAY', style: theme.textTheme.labelMedium),
                  FittedBox(
                    child: Text(
                      formatInr(left.abs()),
                      style: theme.textTheme.displayLarge?.copyWith(color: over ? theme.colorScheme.error : null),
                    ),
                  ),
                  Text('of ${formatInr(cap)} cap', style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.value, required this.color, required this.track});
  final double value;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 18.0;
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, 2 * math.pi, false, base..color = track);
    if (value > 0) canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * value, false, base..color = color);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.color != color || old.track != track;
}
