import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'apartment_lighting_controller.dart';
import 'apartment_window.dart';

class AnimatedLogoTower extends StatelessWidget {
  const AnimatedLogoTower({
    super.key,
    required this.controller,
    required this.animation,
    required this.maxWidth,
    required this.maxHeight,
  });

  final ApartmentLightingController controller;
  final Animation<double> animation;
  final double maxWidth;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([controller, animation]),
      builder: (context, child) {
        final screenSize = MediaQuery.sizeOf(context);
        final rawWidth = math.min(
          maxWidth * 0.82,
          math.min(screenSize.width * 0.76, maxHeight / 1.30),
        );
        final towerWidth = rawWidth.clamp(150.0, 340.0).toDouble();
        final towerHeight = towerWidth * 1.30;
        final value = Curves.easeInOutSine.transform(animation.value);
        final floatOffset = math.sin(value * math.pi * 2) * 1.6 - 4.0;
        final breathe = 0.97 + (math.sin((value * math.pi * 2) + 0.8) * 0.015);
        final now = DateTime.now();
        final windows = controller.windows;

        return RepaintBoundary(
          child: Transform.translate(
            offset: Offset(0, floatOffset),
            child: Opacity(
              opacity: breathe.clamp(0.92, 1.0).toDouble(),
              child: SizedBox(
                width: towerWidth,
                height: towerHeight,
                child: Stack(
                  fit: StackFit.expand,
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _LogoSilhouettePainter(animationValue: value),
                      ),
                    ),
                    Positioned.fill(
                      child: ClipPath(
                        clipper: _LogoTowerClipper(),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _TowerAmbientPainter(
                                  animationValue: value,
                                ),
                              ),
                            ),
                            Positioned.fill(
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final cellWidth = constraints.maxWidth / 12.0;
                                  final cellHeight =
                                      constraints.maxHeight / 14.0;

                                  return Stack(
                                    children: [
                                      for (var row = 0; row < 14; row++)
                                        for (
                                          var column = 0;
                                          column < 12;
                                          column++
                                        )
                                          Positioned(
                                            left: column * cellWidth,
                                            top: row * cellHeight,
                                            width: cellWidth,
                                            height: cellHeight,
                                            child: ApartmentWindow(
                                              opacity:
                                                  windows[row * 12 + column]
                                                      .opacityAt(
                                                        now,
                                                        controller
                                                            .patternStartedAt,
                                                      ),
                                              seed: windows[row * 12 + column]
                                                  .seed,
                                              animationValue: value,
                                            ),
                                          ),
                                    ],
                                  );
                                },
                              ),
                            ),
                            Positioned.fill(
                              child: IgnorePointer(
                                child: Opacity(
                                  opacity:
                                      0.035 +
                                      (math.sin(value * math.pi * 2) * 0.01),
                                  child: Container(
                                    decoration: const BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.bottomCenter,
                                        end: Alignment.topCenter,
                                        colors: [
                                          Color(0x00D7B46A),
                                          Color(0x10D7B46A),
                                          Color(0x00D7B46A),
                                        ],
                                        stops: [0.0, 0.45, 1.0],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: towerWidth * 0.15,
                      right: towerWidth * 0.15,
                      bottom: towerHeight * 0.015,
                      child: Container(
                        height: 8,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          gradient: const LinearGradient(
                            colors: [
                              Color(0x00000000),
                              Color(0x12FFFFFF),
                              Color(0x00000000),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LogoTowerClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();

    final left = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * 0.18,
        size.height * 0.16,
        size.width * 0.16,
        size.height * 0.70,
      ),
      const Radius.circular(16),
    );
    final center = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * 0.39,
        size.height * 0.06,
        size.width * 0.22,
        size.height * 0.88,
      ),
      const Radius.circular(20),
    );
    final right = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * 0.66,
        size.height * 0.18,
        size.width * 0.16,
        size.height * 0.64,
      ),
      const Radius.circular(16),
    );
    final bridge = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * 0.31,
        size.height * 0.55,
        size.width * 0.38,
        size.height * 0.075,
      ),
      const Radius.circular(10),
    );

    path.addRRect(left);
    path.addRRect(center);
    path.addRRect(right);
    path.addRRect(bridge);
    return path;
  }

  @override
  bool shouldReclip(covariant _LogoTowerClipper oldClipper) => false;
}

class _LogoSilhouettePainter extends CustomPainter {
  _LogoSilhouettePainter({required this.animationValue});

  final double animationValue;

  @override
  void paint(Canvas canvas, Size size) {
    final basePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF1C2534).withValues(alpha: 0.12),
          const Color(0xFF111827).withValues(alpha: 0.40),
          const Color(0xFF080D17).withValues(alpha: 0.92),
        ],
      ).createShader(Offset.zero & size);

    final outerGlow = Paint()
      ..shader =
          RadialGradient(
            colors: [const Color(0x163F79FF), const Color(0x00111220)],
          ).createShader(
            Rect.fromCircle(
              center: Offset(size.width * 0.50, size.height * 0.38),
              radius: size.shortestSide * 0.42,
            ),
          );
    canvas.drawCircle(
      Offset(size.width * 0.50, size.height * 0.38),
      size.shortestSide * 0.42,
      outerGlow,
    );

    final left = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * 0.18,
        size.height * 0.18,
        size.width * 0.16,
        size.height * 0.68,
      ),
      const Radius.circular(18),
    );
    final center = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * 0.39,
        size.height * 0.08,
        size.width * 0.22,
        size.height * 0.84,
      ),
      const Radius.circular(22),
    );
    final right = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * 0.66,
        size.height * 0.22,
        size.width * 0.16,
        size.height * 0.60,
      ),
      const Radius.circular(18),
    );
    final bridge = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * 0.31,
        size.height * 0.56,
        size.width * 0.38,
        size.height * 0.08,
      ),
      const Radius.circular(12),
    );

    canvas.drawRRect(left, basePaint);
    canvas.drawRRect(center, basePaint);
    canvas.drawRRect(right, basePaint);
    canvas.drawRRect(bridge, basePaint);
  }

  @override
  bool shouldRepaint(covariant _LogoSilhouettePainter oldDelegate) {
    return oldDelegate.animationValue != animationValue;
  }
}

class _TowerAmbientPainter extends CustomPainter {
  _TowerAmbientPainter({required this.animationValue});

  final double animationValue;

  @override
  void paint(Canvas canvas, Size size) {
    final pulse = math.sin(animationValue * math.pi * 2).abs();
    final glowPaint = Paint()
      ..shader =
          RadialGradient(
            colors: [
              const Color(0x12FFD36E),
              const Color(0x040E1320),
              const Color(0x00000000),
            ],
          ).createShader(
            Rect.fromCircle(
              center: Offset(size.width * 0.50, size.height * 0.40),
              radius: size.shortestSide * (0.26 + pulse * 0.04),
            ),
          );
    canvas.drawCircle(
      Offset(size.width * 0.50, size.height * 0.40),
      size.shortestSide * (0.26 + pulse * 0.04),
      glowPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _TowerAmbientPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue;
  }
}
