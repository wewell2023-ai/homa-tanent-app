import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'building_window_controller.dart';

class AnimatedBuilding extends StatelessWidget {
  const AnimatedBuilding({
    super.key,
    required this.width,
    required this.height,
    required this.animation,
    required this.controller,
  });

  final double width;
  final double height;
  final Animation<double> animation;
  final BuildingWindowController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([animation, controller]),
      builder: (context, child) {
        final value = Curves.easeInOut.transform(animation.value);
        final ambientReveal = _interval(0.46, 0.64, value);
        final buildingReveal = _interval(0.10, 0.34, value);
        final motion = (1.0 - buildingReveal) * 8.0;
        final now = DateTime.now();
        final cells = controller.windows;

        return RepaintBoundary(
          child: Transform.translate(
            offset: Offset(0, motion),
            child: Opacity(
              opacity: (buildingReveal * 1.08).clamp(0.0, 1.0).toDouble(),
              child: SizedBox(
                width: width,
                height: height,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CustomPaint(
                      painter: _BuildingFacadePainter(
                        animationValue: value,
                        cells: cells,
                        patternStartedAt: controller.patternStart,
                        now: now,
                        ambientReveal: ambientReveal,
                      ),
                    ),
                    RepaintBoundary(
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: CurvedHorizonPainter(animationValue: value),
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

  double _interval(double start, double end, double value) {
    if (value <= start) return 0.0;
    if (value >= end) return 1.0;
    return Curves.easeInOut.transform((value - start) / (end - start));
  }
}

class _BuildingFacadePainter extends CustomPainter {
  _BuildingFacadePainter({
    required this.animationValue,
    required this.cells,
    required this.patternStartedAt,
    required this.now,
    required this.ambientReveal,
  });

  final double animationValue;
  final List<BuildingWindowCell> cells;
  final DateTime patternStartedAt;
  final DateTime now;
  final double ambientReveal;

  static const List<Color> _warmPalette = [
    Color(0xFFFFD166),
    Color(0xFFFFC857),
    Color(0xFFFFE39A),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final building = _buildingPath(size);

    canvas.save();
    canvas.translate(0, size.height * 0.018);
    canvas.drawPath(
      building,
      Paint()
        ..color = const Color(0xFF000000).withValues(alpha: 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );
    canvas.restore();

    _paintTowers(canvas, size);

    if (ambientReveal > 0.0) {
      final ambientPaint = Paint()
        ..shader =
            RadialGradient(
              colors: [
                const Color(
                  0x18487DFF,
                ).withValues(alpha: 0.08 + (ambientReveal * 0.11)),
                const Color(0x0008111F),
              ],
            ).createShader(
              Rect.fromCircle(
                center: Offset(size.width * 0.50, size.height * 0.43),
                radius: size.shortestSide * (0.36 + (ambientReveal * 0.05)),
              ),
            );
      canvas.drawCircle(
        Offset(size.width * 0.50, size.height * 0.43),
        size.shortestSide * (0.36 + (ambientReveal * 0.05)),
        ambientPaint,
      );
    }

    canvas.save();
    canvas.clipPath(building);
    _paintWindows(canvas, size);
    canvas.restore();
  }

  void _paintWindows(Canvas canvas, Size size) {
    const rows = BuildingWindowController.rows;
    final glowPaint = Paint()..style = PaintingStyle.fill;
    final windowPaint = Paint()..style = PaintingStyle.fill;
    final framePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.24;

    final towers = <_TowerBand>[
      _TowerBand(
        startColumn: 1,
        columns: 4,
        left: size.width * 0.115,
        top: size.height * 0.305,
        width: size.width * 0.165,
        height: size.height * 0.57,
        brightnessBoost: -0.05,
        outlineOpacity: 0.11,
        dividerOpacity: 0.045,
      ),
      _TowerBand(
        startColumn: 5,
        columns: 6,
        left: size.width * 0.38,
        top: size.height * 0.085,
        width: size.width * 0.24,
        height: size.height * 0.80,
        brightnessBoost: 0.08,
        outlineOpacity: 0.15,
        dividerOpacity: 0.065,
      ),
      _TowerBand(
        startColumn: 12,
        columns: 3,
        left: size.width * 0.705,
        top: size.height * 0.297,
        width: size.width * 0.15,
        height: size.height * 0.591,
        brightnessBoost: -0.02,
        outlineOpacity: 0.12,
        dividerOpacity: 0.05,
      ),
    ];

    for (final cell in cells) {
      final tower = towers.firstWhere(
        (band) =>
            cell.column >= band.startColumn &&
            cell.column < band.startColumn + band.columns,
        orElse: () => const _TowerBand(
          startColumn: -1,
          columns: 0,
          left: 0,
          top: 0,
          width: 0,
          height: 0,
          brightnessBoost: 0,
          outlineOpacity: 0,
          dividerOpacity: 0,
        ),
      );
      if (tower.columns == 0) continue;

      final opacity = cell.opacityAt(now, patternStartedAt);
      final brightness = (opacity + tower.brightnessBoost)
          .clamp(0.0, 1.0)
          .toDouble();
      final warm = _warmPalette[cell.seed % _warmPalette.length];
      final cellWidth = tower.width / tower.columns;
      final cellHeight = tower.height / rows;
      final squareSide = (math.min(cellWidth, cellHeight) * 0.48)
          .clamp(4.0, 6.5)
          .toDouble();
      final localColumn = cell.column - tower.startColumn;
      final left = tower.left + (localColumn * cellWidth);
      final top = tower.top + (cell.row * cellHeight);
      final centeredLeft = left + ((cellWidth - squareSide) * 0.5);
      final centeredTop = top + ((cellHeight - squareSide) * 0.5);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(centeredLeft, centeredTop, squareSide, squareSide),
        Radius.circular(1.7),
      );

      if (brightness > 0.04) {
        glowPaint
          ..color = warm.withValues(alpha: 0.08 + (brightness * 0.09))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.8);
        canvas.drawRRect(rect.inflate(1.0), glowPaint);
      }

      windowPaint.color = Color.lerp(
        const Color(0xFF0A111D),
        warm,
        brightness,
      )!.withValues(alpha: 0.04 + (brightness * 0.48));
      canvas.drawRRect(rect, windowPaint);
      framePaint.color = Color.lerp(
        const Color(0x140A111D),
        const Color(0x26FFF2C7),
        brightness,
      )!.withValues(alpha: 0.10 + (brightness * 0.06));
      canvas.drawRRect(rect, framePaint);
    }

    for (final tower in towers) {
      _paintFloorLines(canvas, tower);
    }
  }

  void _paintTowers(Canvas canvas, Size size) {
    final centerGlow = Paint()
      ..shader =
          RadialGradient(
            colors: [
              const Color(0x15487DFF).withValues(alpha: 0.10),
              const Color(0x0008111F),
            ],
          ).createShader(
            Rect.fromCircle(
              center: Offset(size.width * 0.50, size.height * 0.41),
              radius: size.shortestSide * 0.34,
            ),
          );
    canvas.drawCircle(
      Offset(size.width * 0.50, size.height * 0.41),
      size.shortestSide * 0.34,
      centerGlow,
    );

    final towers = <_TowerBand>[
      _TowerBand(
        startColumn: 1,
        columns: 4,
        left: size.width * 0.115,
        top: size.height * 0.305,
        width: size.width * 0.165,
        height: size.height * 0.57,
        brightnessBoost: -0.05,
        outlineOpacity: 0.11,
        dividerOpacity: 0.045,
      ),
      _TowerBand(
        startColumn: 5,
        columns: 6,
        left: size.width * 0.38,
        top: size.height * 0.085,
        width: size.width * 0.24,
        height: size.height * 0.80,
        brightnessBoost: 0.08,
        outlineOpacity: 0.15,
        dividerOpacity: 0.065,
      ),
      _TowerBand(
        startColumn: 12,
        columns: 3,
        left: size.width * 0.705,
        top: size.height * 0.297,
        width: size.width * 0.15,
        height: size.height * 0.591,
        brightnessBoost: -0.02,
        outlineOpacity: 0.12,
        dividerOpacity: 0.05,
      ),
    ];

    for (final tower in towers) {
      final fillPaint = Paint()
        ..shader =
            LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.lerp(
                  const Color(0xFF1A2435),
                  const Color(0xFF253246),
                  tower.brightnessBoost > 0 ? 1.0 : 0.0,
                )!.withValues(alpha: 0.95),
                Color.lerp(
                  const Color(0xFF111927),
                  const Color(0xFF0D1521),
                  tower.brightnessBoost > 0 ? 1.0 : 0.0,
                )!.withValues(alpha: 0.95),
                const Color(0xFF080E17),
              ],
            ).createShader(
              Rect.fromLTWH(tower.left, tower.top, tower.width, tower.height),
            );
      final outlinePaint = Paint()
        ..color = const Color(
          0x22FFFFFF,
        ).withValues(alpha: tower.outlineOpacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..strokeJoin = StrokeJoin.round;

      final towerPath = RRect.fromRectAndRadius(
        Rect.fromLTWH(tower.left, tower.top, tower.width, tower.height),
        Radius.circular(size.shortestSide * 0.018),
      );
      canvas.drawRRect(towerPath, fillPaint);
      canvas.drawRRect(towerPath, outlinePaint);

      final bottomFade = Paint()
        ..shader =
            const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x00000000), Color(0x88090F18)],
            ).createShader(
              Rect.fromLTWH(
                tower.left,
                tower.top + tower.height - 16,
                tower.width,
                16,
              ),
            );
      canvas.drawRect(
        Rect.fromLTWH(
          tower.left,
          tower.top + tower.height - 16,
          tower.width,
          16,
        ),
        bottomFade,
      );
    }
  }

  Path _buildingPath(Size size) {
    final leftTower = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * 0.115,
        size.height * 0.305,
        size.width * 0.165,
        size.height * 0.57,
      ),
      Radius.circular(size.shortestSide * 0.015),
    );
    final centerTower = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * 0.38,
        size.height * 0.085,
        size.width * 0.24,
        size.height * 0.80,
      ),
      Radius.circular(size.shortestSide * 0.018),
    );
    final rightTower = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * 0.705,
        size.height * 0.297,
        size.width * 0.15,
        size.height * 0.591,
      ),
      Radius.circular(size.shortestSide * 0.014),
    );

    final path = Path()
      ..addRRect(leftTower)
      ..addRRect(centerTower)
      ..addRRect(rightTower);
    return path;
  }

  void _paintFloorLines(Canvas canvas, _TowerBand tower) {
    final linePaint = Paint()
      ..color = const Color(0x14FFFFFF).withValues(alpha: tower.dividerOpacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5;

    for (var row = 2; row < BuildingWindowController.rows; row += 3) {
      final y =
          tower.top + (tower.height / BuildingWindowController.rows) * row;
      canvas.drawLine(
        Offset(tower.left + (tower.width * 0.12), y),
        Offset(tower.left + (tower.width * 0.88), y),
        linePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BuildingFacadePainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
        oldDelegate.patternStartedAt != patternStartedAt ||
        oldDelegate.now != now ||
        oldDelegate.ambientReveal != ambientReveal ||
        oldDelegate.cells != cells;
  }
}

class CurvedHorizonPainter extends CustomPainter {
  CurvedHorizonPainter({required this.animationValue}) : super();

  final double animationValue;

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width * 0.50;
    final towerBottomY = size.height * 0.875;
    final hiddenHeight = (size.height * 0.018).clamp(14.0, 22.0).toDouble();
    final arcEdgeY = towerBottomY - hiddenHeight;
    final arcCenterY = arcEdgeY - (size.height * 0.016).clamp(12.0, 20.0);
    final fillBottomY =
        arcEdgeY + (size.height * 0.024).clamp(18.0, 30.0).toDouble();
    final curveWidth = size.width * 1.52;
    final left = centerX - (curveWidth / 2);
    final right = centerX + (curveWidth / 2);

    final fillPath = Path()
      ..moveTo(left, arcEdgeY)
      ..quadraticBezierTo(centerX, arcCenterY, right, arcEdgeY)
      ..lineTo(right, fillBottomY)
      ..lineTo(left, fillBottomY)
      ..close();

    final fillPaint = Paint()
      ..color = const Color(0xFF08111F).withValues(alpha: 0.98)
      ..style = PaintingStyle.fill;
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(left, arcEdgeY - 2.0, right, fillBottomY));
    canvas.drawPath(fillPath, fillPaint);
    canvas.restore();

    final strokePath = Path()
      ..moveTo(left, arcEdgeY)
      ..quadraticBezierTo(centerX, arcCenterY, right, arcEdgeY);
    final strokePaint = Paint()
      ..color = const Color(0xFFD7B46A).withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.8);
    canvas.drawPath(strokePath, strokePaint);

    final centerGlow = Paint()
      ..color = const Color(0xFFD7B46A).withValues(alpha: 0.12)
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 24);
    canvas.drawCircle(
      Offset(centerX, arcEdgeY + 1),
      size.width * 0.075,
      centerGlow,
    );
  }

  @override
  bool shouldRepaint(covariant CurvedHorizonPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue;
  }
}

class _TowerBand {
  const _TowerBand({
    required this.startColumn,
    required this.columns,
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    required this.brightnessBoost,
    required this.outlineOpacity,
    required this.dividerOpacity,
  });

  final int startColumn;
  final int columns;
  final double left;
  final double top;
  final double width;
  final double height;
  final double brightnessBoost;
  final double outlineOpacity;
  final double dividerOpacity;
}
