import 'package:flutter/animation.dart';

class SplashTimelineController {
  SplashTimelineController({required TickerProvider vsync})
    : _controller = AnimationController(
        vsync: vsync,
        duration: const Duration(milliseconds: 5000),
      )..repeat();

  final AnimationController _controller;

  Animation<double> get animation => _controller;

  double get buildingReveal => _interval(0.10, 0.34);

  double get ambientReveal => _interval(0.46, 0.64);

  double get logoReveal => _interval(0.60, 0.74);

  double get taglineReveal => _interval(0.70, 0.82);

  double get loadingReveal => _interval(0.80, 0.92);

  void dispose() {
    _controller.dispose();
  }

  double _interval(double start, double end) {
    final value = _controller.value;
    if (value <= start) return 0.0;
    if (value >= end) return 1.0;
    return Curves.easeInOut.transform((value - start) / (end - start));
  }
}
