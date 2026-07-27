import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

class BuildingWindowCell {
  const BuildingWindowCell({
    required this.row,
    required this.column,
    required this.delayMs,
    required this.fadeInMs,
    required this.holdMs,
    required this.fadeOutMs,
    required this.seed,
    required this.targetOpacity,
    required this.persistent,
    required this.blinkOnce,
  });

  final int row;
  final int column;
  final int delayMs;
  final int fadeInMs;
  final int holdMs;
  final int fadeOutMs;
  final int seed;
  final double targetOpacity;
  final bool persistent;
  final bool blinkOnce;

  double opacityAt(DateTime now, DateTime startedAt) {
    final elapsed = now.difference(startedAt).inMilliseconds - delayMs;
    if (elapsed <= 0) return 0.0;

    final fadeInProgress = (elapsed / fadeInMs).clamp(0.0, 1.0).toDouble();
    final fadeIn = Curves.easeInOutCubic.transform(fadeInProgress);
    var opacity = targetOpacity * fadeIn;

    if (blinkOnce &&
        elapsed > (fadeInMs * 0.72) &&
        elapsed < (fadeInMs + 260)) {
      final blinkElapsed = (elapsed - fadeInMs).clamp(0, 260).toDouble();
      final dip =
          1.0 - (math.sin((blinkElapsed / 260.0) * math.pi)).abs() * 0.36;
      opacity *= dip;
    }

    final afterFade = elapsed - fadeInMs;
    if (afterFade <= 0) return opacity.clamp(0.0, 1.0).toDouble();

    if (persistent) {
      final settle =
          0.92 + (math.sin((afterFade / 1800.0) + seed) * 0.03).abs();
      return (targetOpacity * settle).clamp(0.0, 1.0).toDouble();
    }

    if (afterFade <= holdMs) {
      final holdPulse =
          0.94 + (math.sin((afterFade / 1500.0) + seed) * 0.02).abs();
      return (targetOpacity * holdPulse).clamp(0.0, 1.0).toDouble();
    }

    final fadeOutElapsed = (afterFade - holdMs).clamp(0, fadeOutMs).toDouble();
    final fadeOutProgress = (fadeOutElapsed / fadeOutMs)
        .clamp(0.0, 1.0)
        .toDouble();
    final easedOut = Curves.easeInOutCubic.transform(fadeOutProgress);
    return lerpDouble(opacity, 0.0, easedOut)!.clamp(0.0, 1.0).toDouble();
  }
}

class BuildingWindowController extends ChangeNotifier {
  BuildingWindowController({math.Random? random})
    : _random = random ?? math.Random() {
    _patternStart = DateTime.now();
    _windows = _createPattern();
    _scheduleNextPattern();
  }

  static const int rows = 22;
  static const int columns = 16;

  final math.Random _random;
  late List<BuildingWindowCell> _windows;
  late DateTime _patternStart;
  Timer? _timer;

  List<BuildingWindowCell> get windows => _windows;
  DateTime get patternStart => _patternStart;

  List<BuildingWindowCell> _createPattern({List<double>? currentValues}) {
    return List<BuildingWindowCell>.generate(rows * columns, (index) {
      final row = index ~/ columns;
      final column = index % columns;
      final from = currentValues == null ? 0.0 : currentValues[index];
      final baseBrightness = switch ((row + column) % 4) {
        0 => 0.50,
        1 => 0.44,
        2 => 0.40,
        _ => 0.46,
      };
      final lit = row > 1 && row < rows - 2 && _random.nextDouble() > 0.54;
      final target = lit ? baseBrightness + (_random.nextDouble() * 0.12) : 0.0;
      return BuildingWindowCell(
        row: row,
        column: column,
        delayMs: 700 + _random.nextInt(1700),
        fadeInMs: 480 + _random.nextInt(740),
        holdMs: 700 + _random.nextInt(1900),
        fadeOutMs: 680 + _random.nextInt(980),
        seed: _random.nextInt(1 << 31),
        targetOpacity: from > 0.0 ? math.max(from, target) : target,
        persistent: lit && _random.nextDouble() > 0.74,
        blinkOnce: lit && _random.nextDouble() > 0.74,
      );
    });
  }

  void _scheduleNextPattern() {
    _timer?.cancel();
    _timer = Timer(
      Duration(milliseconds: 5600 + _random.nextInt(2400)),
      _advancePattern,
    );
  }

  void _advancePattern() {
    final now = DateTime.now();
    final currentValues = _windows
        .map((cell) => cell.opacityAt(now, _patternStart))
        .toList(growable: false);
    _windows = _createPattern(currentValues: currentValues);
    _patternStart = now;
    notifyListeners();
    _scheduleNextPattern();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
