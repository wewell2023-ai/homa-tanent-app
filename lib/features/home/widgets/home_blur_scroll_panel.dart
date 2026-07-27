import 'dart:ui';

import 'package:flutter/cupertino.dart';

import '../../../design_system/design_system.dart';

/// Frosted liquid-glass sheet that scrolls over the fixed hero.
class HomeBlurScrollPanel extends StatelessWidget {
  const HomeBlurScrollPanel({
    super.key,
    required this.child,
    this.borderRadius = 32,
  });

  final Widget child;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.vertical(top: Radius.circular(borderRadius));

    return ClipRRect(
      borderRadius: radius,
      child: Stack(
        children: [
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 42, sigmaY: 42),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.surface.withValues(alpha: 0.14),
                    AppColors.background.withValues(alpha: 0.06),
                  ],
                ),
                border: Border.all(
                  color: CupertinoColors.white.withValues(alpha: 0.32),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.05),
                    blurRadius: 36,
                    offset: const Offset(0, -8),
                  ),
                  BoxShadow(
                    color: CupertinoColors.white.withValues(alpha: 0.22),
                    blurRadius: 0,
                    spreadRadius: 0.5,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: child,
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 56,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      CupertinoColors.white.withValues(alpha: 0.12),
                      CupertinoColors.white.withValues(alpha: 0.03),
                      CupertinoColors.transparent,
                    ],
                    stops: const [0, 0.35, 1],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 10,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: CupertinoColors.white.withValues(alpha: 0.42),
                  borderRadius: BorderRadius.circular(2),
                  boxShadow: [
                    BoxShadow(
                      color: CupertinoColors.black.withValues(alpha: 0.08),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
