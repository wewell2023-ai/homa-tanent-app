import 'package:flutter/cupertino.dart';

import '../../../widgets/app_logo.dart';

class LogoFade extends StatelessWidget {
  const LogoFade({super.key, required this.animation});

  final Animation<double> animation;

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
        final logoOpacity = _interval(0.60, 0.74, value);
        final taglineOpacity = _interval(0.70, 0.82, value);

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Opacity(opacity: logoOpacity, child: const AppLogo(size: 72)),
            const SizedBox(height: 10),
            Opacity(
              opacity: taglineOpacity * 0.72,
              child: Text(
                'Living smarter. Together.',
                textAlign: TextAlign.center,
                style: CupertinoTheme.of(context).textTheme.textStyle.copyWith(
                  color: const Color(0xFFE8EEF9),
                  fontSize: 12,
                  fontWeight: FontWeight.w300,
                  letterSpacing: 1.25,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
