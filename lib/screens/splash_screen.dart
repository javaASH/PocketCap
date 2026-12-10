import 'package:flutter/material.dart';

import '../ui/logo.dart';
import '../ui/theme.dart';

/// Shown while PocketCap loads. Same navy as Android's launch screen, so the hand-over is seamless.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Scaffold(
      backgroundColor: Brand.navy,
      body: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: reduceMotion ? 1 : 0.85, end: 1),
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeOutBack,
          builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const PocketCapLogo(size: 112),
              const SizedBox(height: 20),
              Text(
                'PocketCap',
                style: text.displaySmall?.copyWith(color: Colors.white, fontFamily: 'Bricolage', fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text('Your daily spending cap', style: text.bodyLarge?.copyWith(color: Brand.cream.withValues(alpha: 0.75))),
            ],
          ),
        ),
      ),
    );
  }
}
