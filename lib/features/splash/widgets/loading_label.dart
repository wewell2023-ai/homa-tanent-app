import 'dart:math' as math;

import 'package:flutter/cupertino.dart';

class LoadingLabel extends StatelessWidget {
  const LoadingLabel({super.key, required this.animation, required this.text});

  final Animation<double> animation;
  final String text;

  double _interval(double start, double end, double value) {
    if (value <= start) return 0.0;
    if (value >= end) return 1.0;
    return Curves.easeInOut.transform((value - start) / (end - start));
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final value = Curves.easeInOut.transform(animation.value);
        final reveal = _interval(0.80, 0.92, value);
        final pulse =
            0.82 + (math.sin((value * math.pi * 2) + 0.9).abs() * 0.18);
        final opacity = (reveal * pulse).clamp(0.0, 1.0).toDouble();

        return Opacity(
          opacity: opacity,
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFFEFEDE3),
              fontSize: 12,
              fontWeight: FontWeight.w300,
              letterSpacing: 2.15,
            ),
          ),
        );
      },
    );
  }
}
