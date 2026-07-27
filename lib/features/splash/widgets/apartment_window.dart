import 'dart:math' as math;

import 'package:flutter/material.dart';

class ApartmentWindow extends StatelessWidget {
  const ApartmentWindow({
    super.key,
    required this.opacity,
    required this.seed,
    required this.animationValue,
  });

  final double opacity;
  final int seed;
  final double animationValue;

  static const List<Color> _warmPalette = [
    Color(0xFFFFE7A6),
    Color(0xFFFFD36E),
    Color(0xFFFFC857),
  ];

  @override
  Widget build(BuildContext context) {
    final eased = Curves.easeInOutCubic.transform(
      opacity.clamp(0.0, 1.0).toDouble(),
    );
    final color = _warmPalette[seed % _warmPalette.length];
    final subtleFlicker =
        0.994 +
        (math.sin((animationValue * math.pi * 2) + seed.toDouble()) * 0.008);
    final glowOpacity = (eased * 0.05).clamp(0.0, 0.08).toDouble();

    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxSide = math.min(constraints.maxWidth, constraints.maxHeight);
          final windowSide = (maxSide * 0.56).clamp(4.0, 7.0).toDouble();
          final borderRadius = BorderRadius.circular(
            windowSide <= 4.5 ? 1.5 : 2.0,
          );

          return Center(
            child: Transform.scale(
              scale: (0.985 + (eased * 0.02) * subtleFlicker)
                  .clamp(0.96, 1.02)
                  .toDouble(),
              child: Opacity(
                opacity: (0.01 + (eased * 0.24)).clamp(0.0, 0.36).toDouble(),
                child: SizedBox(
                  width: windowSide,
                  height: windowSide,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: borderRadius,
                      color: Color.lerp(
                        const Color(0xFF0B1220),
                        color,
                        eased,
                      )!.withValues(alpha: 0.04 + (eased * 0.18)),
                      boxShadow: glowOpacity <= 0.01
                          ? const []
                          : [
                              BoxShadow(
                                color: color.withValues(alpha: glowOpacity),
                                blurRadius: 1.2 + (eased * 1.3),
                                spreadRadius: -1.2,
                              ),
                            ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
