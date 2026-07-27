import 'dart:math' as math;

import 'package:flutter/material.dart';

class FloatingParticles extends StatelessWidget {
  const FloatingParticles({
    super.key,
    required this.animation,
    required this.seed,
  });

  final Animation<double> animation;
  final int seed;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final progress = Curves.easeInOut.transform(animation.value);
        return CustomPaint(
          painter: _FloatingParticlesPainter(
            animationValue: progress,
            seed: seed,
          ),
          child: const SizedBox.expand(),
        );
      },
    );
  }
}

class _FloatingParticlesPainter extends CustomPainter {
  _FloatingParticlesPainter({required this.animationValue, required this.seed});

  final double animationValue;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    final offset = (seed % 17) / 17.0;
    const count = 14;

    for (var index = 0; index < count; index++) {
      final phase = (index / count) + animationValue;
      final drift = math.sin((phase * math.pi * 2) + seed) * 0.012;
      final x =
          size.width * (0.10 + offset * 0.05 + (index % 5) * 0.18) +
          (drift * size.width);
      final y =
          size.height * (0.12 + (index ~/ 5) * 0.26) +
          math.cos((phase * math.pi * 2) + index) * 6;
      final radius = 0.9 + (index % 3) * 0.25;
      final opacity = 0.018 + (index % 4) * 0.007;
      paint.color = const Color(0xFFF0F6FF).withValues(alpha: opacity);
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _FloatingParticlesPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
        oldDelegate.seed != seed;
  }
}
