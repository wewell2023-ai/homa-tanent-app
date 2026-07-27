import 'dart:math' as math;

import 'package:flutter/material.dart';

class AtmospherePainter extends CustomPainter {
  AtmospherePainter({
    required this.animation,
    required this.seed,
    required this.buildingGlow,
  }) : super(repaint: animation);

  final Animation<double> animation;
  final int seed;
  final double buildingGlow;

  @override
  void paint(Canvas canvas, Size size) {
    final progress = Curves.easeInOut.transform(animation.value);
    final rect = Offset.zero & size;

    canvas.drawRect(rect, Paint()..color = const Color(0xFF08111F));

    _paintGlow(
      canvas,
      center: Offset(size.width * 0.50, size.height * 0.22),
      radius: size.shortestSide * 0.50,
      colors: const [Color(0x2A2E63C7), Color(0x1208111F), Color(0x0008111F)],
      shift: math.sin(progress * math.pi * 2) * 0.006,
    );

    _paintGlow(
      canvas,
      center: Offset(size.width * 0.52, size.height * 0.60),
      radius: size.shortestSide * 0.24,
      colors: const [Color(0x143F79FF), Color(0x0008111F)],
      shift: math.cos(progress * math.pi * 2) * 0.004,
    );

    final buildingReveal = _interval(0.46, 0.64, progress);
    if (buildingReveal > 0.0) {
      _paintGlow(
        canvas,
        center: Offset(size.width * 0.51, size.height * 0.48),
        radius: size.shortestSide * (0.28 + (buildingReveal * 0.06)),
        colors: [
          const Color(
            0x11487DFF,
          ).withValues(alpha: 0.08 + (buildingReveal * 0.10)),
          const Color(0x0008111F),
        ],
        shift: 0.0,
      );
    }
    _paintCenterGroundGlow(canvas, size, buildingReveal);

    _paintSkyline(canvas, size);
    _paintVignette(canvas, size);
  }

  double _interval(double start, double end, double value) {
    if (value <= start) return 0.0;
    if (value >= end) return 1.0;
    return Curves.easeInOut.transform((value - start) / (end - start));
  }

  void _paintGlow(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required List<Color> colors,
    required double shift,
  }) {
    final offset = center.translate(shift * 120, shift * 78);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: colors,
      ).createShader(Rect.fromCircle(center: offset, radius: radius));
    canvas.drawCircle(offset, radius, paint);
  }

  void _paintCenterGroundGlow(Canvas canvas, Size size, double buildingReveal) {
    final center = Offset(size.width * 0.50, size.height * 0.888);
    final glowPaint = Paint()
      ..color = const Color(
        0xFFD7B46A,
      ).withValues(alpha: 0.08 + (buildingReveal * 0.01))
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20);
    canvas.drawCircle(center, size.shortestSide * 0.055, glowPaint);
  }

  void _paintSkyline(Canvas canvas, Size size) {
    final outlinePaint = Paint()
      ..color = const Color(0xFF0A1321).withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fillPaint = Paint()
      ..color = const Color(0xFF09101A).withValues(alpha: 0.04)
      ..style = PaintingStyle.fill;

    final leftTower = _skylinePath(
      size,
      left: size.width * 0.05,
      width: size.width * 0.13,
      baseY: size.height * 0.92,
      heights: [0.10, 0.16, 0.12, 0.22, 0.14],
    );
    final centerTower = _skylinePath(
      size,
      left: size.width * 0.23,
      width: size.width * 0.18,
      baseY: size.height * 0.90,
      heights: [0.14, 0.20, 0.10, 0.26, 0.16, 0.18],
    );
    final rightTower = _skylinePath(
      size,
      left: size.width * 0.76,
      width: size.width * 0.14,
      baseY: size.height * 0.91,
      heights: [0.08, 0.14, 0.12, 0.18, 0.10],
    );

    for (final path in [leftTower, centerTower, rightTower]) {
      canvas.drawPath(path, fillPaint);
      canvas.drawPath(path, outlinePaint);
    }
  }

  Path _skylinePath(
    Size size, {
    required double left,
    required double width,
    required double baseY,
    required List<double> heights,
  }) {
    final path = Path();
    final step = width / heights.length;
    path.moveTo(left, baseY);
    path.lineTo(left, baseY - (size.height * heights.first));
    for (var index = 0; index < heights.length; index++) {
      final x = left + (step * index);
      final top = baseY - (size.height * heights[index]);
      path.lineTo(x, top);
      path.lineTo(x + step, top);
    }
    path.lineTo(left + width, baseY);
    path.close();
    return path;
  }

  void _paintVignette(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = RadialGradient(
        colors: const [Color(0x00000000), Color(0x6408111F)],
        stops: const [0.68, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(covariant AtmospherePainter oldDelegate) {
    return oldDelegate.seed != seed || oldDelegate.buildingGlow != buildingGlow;
  }
}
