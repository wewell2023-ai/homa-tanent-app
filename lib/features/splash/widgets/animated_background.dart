import 'package:flutter/material.dart';

import 'background_painter.dart';

class AnimatedBackground extends StatelessWidget {
  const AnimatedBackground({
    super.key,
    required this.animation,
    required this.seed,
  });

  final Animation<double> animation;
  final int seed;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, child) {
          return CustomPaint(
            painter: SplashBackgroundPainter(
              animationValue: Curves.easeInOutSine.transform(animation.value),
              seed: seed,
            ),
            child: const SizedBox.expand(),
          );
        },
      ),
    );
  }
}
