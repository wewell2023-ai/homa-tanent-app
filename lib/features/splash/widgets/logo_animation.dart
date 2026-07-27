import 'dart:math' as math;

import 'package:flutter/cupertino.dart';

class LogoAnimation extends StatelessWidget {
  const LogoAnimation({super.key, required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final v = Curves.easeInOutSine.transform(animation.value);
        final wave = math.sin(v * math.pi * 2);
        final floatY = wave * 2.8;
        final scale = 0.992 + (math.sin((v * math.pi * 2) + 0.55) * 0.006);
        final opacity = 0.94 + (math.sin((v * math.pi * 2) + 1.2) * 0.03);

        return Transform.translate(
          offset: Offset(0, floatY),
          child: Transform.scale(
            scale: scale,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Opacity(
                  opacity: opacity.clamp(0.92, 1.0).toDouble(),
                  child: RichText(
                    textAlign: TextAlign.center,
                    text: const TextSpan(
                      children: [
                        TextSpan(
                          text: 'HOM',
                          style: TextStyle(
                            color: Color(0xFFF6F8FC),
                            fontSize: 34,
                            fontWeight: FontWeight.w300,
                            letterSpacing: 7.8,
                            height: 1.0,
                          ),
                        ),
                        TextSpan(
                          text: 'Ai',
                          style: TextStyle(
                            color: Color(0xFFD7B46A),
                            fontSize: 34,
                            fontWeight: FontWeight.w300,
                            letterSpacing: 7.8,
                            height: 1.0,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Opacity(
                  opacity: 0.68,
                  child: Text(
                    'Living smarter. Together.',
                    textAlign: TextAlign.center,
                    style: CupertinoTheme.of(context).textTheme.textStyle
                        .copyWith(
                          color: const Color(0xFFE8EEF9),
                          fontSize: 12,
                          fontWeight: FontWeight.w300,
                          letterSpacing: 1.3,
                        ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
