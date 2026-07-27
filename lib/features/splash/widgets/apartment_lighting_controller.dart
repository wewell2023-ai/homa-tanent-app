import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

class ApartmentCell {
  const ApartmentCell({
    required this.row,
    required this.column,
    required this.fromOpacity,
    required this.toOpacity,
    required this.delayMs,
    required this.durationMs,
    required this.seed,
    required this.persistent,
  });

  final int row;
  final int column;
  final double fromOpacity;
  final double toOpacity;
  final int delayMs;
  final int durationMs;
  final int seed;
  final bool persistent;

  double opacityAt(DateTime now, DateTime patternStartedAt) {
    final elapsedMs = now.difference(patternStartedAt).inMilliseconds - delayMs;
    if (elapsedMs <= 0) return fromOpacity;
    final progress = (elapsedMs / durationMs).clamp(0.0, 1.0).toDouble();
    final eased = Curves.easeInOutCubic.transform(progress);
    return lerpDouble(
      fromOpacity,
      toOpacity,
      eased,
    )!.clamp(0.0, 1.0).toDouble();
  }
}

class ApartmentLightingController extends ChangeNotifier {
  ApartmentLightingController({math.Random? random})
    : _random = random ?? math.Random() {
    _patternStartedAt = DateTime.now();
    _windows = _createInitialPattern();
    _scheduleNextPattern();
  }

  final math.Random _random;
  late List<ApartmentCell> _windows;
  late DateTime _patternStartedAt;
  Timer? _patternTimer;

  List<ApartmentCell> get windows => _windows;
  DateTime get patternStartedAt => _patternStartedAt;

  List<ApartmentCell> _createInitialPattern() {
    return List<ApartmentCell>.generate(168, (index) {
      final row = index ~/ 12;
      final column = index % 12;
      final baseOn = row >= 1 && row <= 12 && _random.nextDouble() > 0.58;
      return ApartmentCell(
        row: row,
        column: column,
        fromOpacity: 0.0,
        toOpacity: baseOn ? _windowIntensity(row, column) : 0.0,
        delayMs: _random.nextInt(2400),
        durationMs: 520 + _random.nextInt(780),
        seed: _random.nextInt(1 << 31),
        persistent: baseOn && _random.nextDouble() < 0.28,
      );
    });
  }

  void _scheduleNextPattern() {
    _patternTimer?.cancel();
    final interval = Duration(milliseconds: 5000 + _random.nextInt(3000));
    _patternTimer = Timer(interval, _advancePattern);
  }

  void _advancePattern() {
    final now = DateTime.now();
    final currentValues = _windows
        .map((cell) => cell.opacityAt(now, _patternStartedAt))
        .toList(growable: false);
    final waveRows = <int>{};
    if (_random.nextDouble() > 0.76) {
      final center = _random.nextInt(8) + 2;
      waveRows.addAll({center - 1, center, center + 1});
    }

    final nextWindows = <ApartmentCell>[];
    for (var index = 0; index < _windows.length; index++) {
      final cell = _windows[index];
      final current = currentValues[index];
      final neighbors = _neighborStrength(currentValues, cell.row, cell.column);
      final persistent = cell.persistent || _random.nextDouble() < 0.05;
      final waveBoost = waveRows.contains(cell.row)
          ? 0.18 + (_random.nextDouble() * 0.10)
          : 0.0;

      final shouldStayLit = current > 0.42
          ? _random.nextDouble() <
                (0.56 + neighbors * 0.10 + waveBoost * 0.08).clamp(0.0, 0.95)
          : _random.nextDouble() <
                (0.14 + neighbors * 0.10 + waveBoost * 0.10).clamp(0.0, 0.82);

      final target = persistent
          ? math.max(current, 0.84 + _random.nextDouble() * 0.16)
          : (shouldStayLit
                ? _windowIntensity(cell.row, cell.column) + waveBoost * 0.7
                : 0.0);

      nextWindows.add(
        ApartmentCell(
          row: cell.row,
          column: cell.column,
          fromOpacity: current,
          toOpacity: target.clamp(0.0, 1.0).toDouble(),
          delayMs: _random.nextInt(900),
          durationMs: 400 + _random.nextInt(800),
          seed: _random.nextInt(1 << 31),
          persistent: persistent,
        ),
      );
    }

    _windows = nextWindows;
    _patternStartedAt = now;
    notifyListeners();
    _scheduleNextPattern();
  }

  double _neighborStrength(List<double> values, int row, int column) {
    var total = 0;
    var count = 0;
    for (final delta in const [(-1, 0), (1, 0), (0, -1), (0, 1)]) {
      final r = row + delta.$1;
      final c = column + delta.$2;
      if (r < 0 || r >= 14 || c < 0 || c >= 12) continue;
      count++;
      if (values[r * 12 + c] > 0.55) total++;
    }
    return count == 0 ? 0.0 : total / count;
  }

  double _windowIntensity(int row, int column) {
    final band = (row + column) % 3;
    return switch (band) {
      0 => 0.78,
      1 => 0.66,
      _ => 0.56,
    };
  }

  @override
  void dispose() {
    _patternTimer?.cancel();
    super.dispose();
  }
}
