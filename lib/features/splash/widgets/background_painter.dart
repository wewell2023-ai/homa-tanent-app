import 'dart:math' as math;

import 'package:flutter/material.dart';

class SplashBackgroundPainter extends CustomPainter {
  SplashBackgroundPainter({required this.animationValue, required this.seed});

  final double animationValue;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    final basePaint = Paint()..color = const Color(0xFF0B1220);
    canvas.drawRect(rect, basePaint);

    _paintGlow(
      canvas,
      center: Offset(size.width * 0.50, size.height * 0.22),
      radius: size.shortestSide * 0.48,
      colors: const [Color(0x32487DFF), Color(0x120E1320), Color(0x000E1320)],
      animationShift: math.sin(animationValue * math.pi * 2) * 0.010,
    );

    _paintGlow(
      canvas,
      center: Offset(size.width * 0.22, size.height * 0.78),
      radius: size.shortestSide * 0.26,
      colors: const [Color(0x143F79FF), Color(0x000E1320)],
      animationShift: math.cos(animationValue * math.pi * 2) * 0.008,
    );

    _paintSilhouettes(canvas, size);
    _paintGlassReflections(canvas, size);
    _paintParticles(canvas, size);
  }

  void _paintGlow(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required List<Color> colors,
    required double animationShift,
  }) {
    final paint = Paint()
      ..shader = RadialGradient(colors: colors).createShader(
        Rect.fromCircle(
          center: center.translate(animationShift * 120, animationShift * 80),
          radius: radius,
        ),
      );
    canvas.drawCircle(
      center.translate(animationShift * 120, animationShift * 80),
      radius,
      paint,
    );
  }

  void _paintSilhouettes(Canvas canvas, Size size) {
    final silhouettePaint = Paint()
      ..color = const Color(0xFF0B1220).withValues(alpha: 0.09)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    final softFillPaint = Paint()
      ..color = const Color(0xFF0B1220).withValues(alpha: 0.04)
      ..style = PaintingStyle.fill;

    final accentPaint = Paint()
      ..color = const Color(0x14FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..strokeCap = StrokeCap.round;

    final buildings = <Path>[
      _outlinePath(
        size,
        left: size.width * 0.05,
        width: size.width * 0.16,
        height: size.height * 0.18,
        baseY: size.height * 0.88,
        steppedTop: [0.26, 0.18, 0.14, 0.22],
      ),
      _outlinePath(
        size,
        left: size.width * 0.20,
        width: size.width * 0.11,
        height: size.height * 0.26,
        baseY: size.height * 0.86,
        steppedTop: [0.20, 0.14, 0.18, 0.12, 0.16],
      ),
      _outlinePath(
        size,
        left: size.width * 0.33,
        width: size.width * 0.22,
        height: size.height * 0.32,
        baseY: size.height * 0.84,
        steppedTop: [0.14, 0.08, 0.12, 0.06, 0.16, 0.10],
      ),
      _outlinePath(
        size,
        left: size.width * 0.59,
        width: size.width * 0.12,
        height: size.height * 0.24,
        baseY: size.height * 0.87,
        steppedTop: [0.22, 0.12, 0.18, 0.16],
      ),
      _outlinePath(
        size,
        left: size.width * 0.74,
        width: size.width * 0.16,
        height: size.height * 0.20,
        baseY: size.height * 0.89,
        steppedTop: [0.18, 0.12, 0.10, 0.16],
      ),
    ];

    for (final building in buildings) {
      canvas.drawPath(building, softFillPaint);
      canvas.drawPath(building, silhouettePaint);
    }

    for (var index = 0; index < 9; index++) {
      final y = size.height * (0.72 + index * 0.012);
      canvas.drawLine(
        Offset(size.width * 0.05, y),
        Offset(size.width * 0.94, y),
        accentPaint,
      );
    }

    canvas.drawLine(
      Offset(size.width * 0.03, size.height * 0.88),
      Offset(size.width * 0.97, size.height * 0.88),
      Paint()
        ..color = const Color(0x0FFFFFFF)
        ..strokeWidth = 1.0,
    );
  }

  Path _outlinePath(
    Size size, {
    required double left,
    required double width,
    required double height,
    required double baseY,
    required List<double> steppedTop,
  }) {
    final path = Path();
    final stepWidth = width / steppedTop.length;
    final topY = baseY - height;

    path.moveTo(left, baseY);
    path.lineTo(left, topY + (height * steppedTop.first));
    for (var index = 0; index < steppedTop.length; index++) {
      final x = left + (stepWidth * index);
      final roof = topY + (height * steppedTop[index]);
      path.lineTo(x, roof);
      path.lineTo(x + stepWidth, roof);
    }
    path.lineTo(left + width, baseY);
    path.close();
    return path;
  }

  void _paintGlassReflections(Canvas canvas, Size size) {
    final reflectionPaint = Paint()
      ..shader =
          const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0x1AFFFFFF), Color(0x00000000)],
          ).createShader(
            Rect.fromLTWH(
              size.width * 0.05,
              size.height * 0.12,
              size.width * 0.46,
              size.height * 0.26,
            ),
          );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.05,
          size.height * 0.10,
          size.width * 0.42,
          size.height * 0.24,
        ),
        const Radius.circular(42),
      ),
      reflectionPaint,
    );
  }

  void _paintParticles(Canvas canvas, Size size) {
    final particlePaint = Paint()..style = PaintingStyle.fill;
    final count = 12;
    final offset = (seed % 19) / 19.0;

    for (var index = 0; index < count; index++) {
      final phase = (index / count) + animationValue;
      final wobble = math.sin((phase * math.pi * 2) + (seed % 17)) * 0.018;
      final x =
          size.width * (0.11 + offset * 0.03 + (index % 6) * 0.14) +
          wobble * size.width;
      final y =
          size.height * (0.14 + offset * 0.03 + (index ~/ 6) * 0.26) +
          math.cos((phase * math.pi * 2) + index) * 8;
      final radius = 1.0 + (index % 3) * 0.4;
      final opacity = 0.025 + (index % 4) * 0.008;
      particlePaint.color = const Color(0xFFE8EEF9).withValues(alpha: opacity);
      canvas.drawCircle(Offset(x, y), radius, particlePaint);
    }
  }

  @override
  bool shouldRepaint(covariant SplashBackgroundPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
        oldDelegate.seed != seed;
  }
}
