import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../design_system/design_system.dart'; // Assuming AppSpacing is in design_system.dart

class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    this.borderRadius = 0,
    this.tint = CupertinoColors.white,
    this.borderColor = CupertinoColors.white,
    this.padding = EdgeInsets.zero,
    required this.child,
  });

  final double borderRadius;
  final Color tint;
  final Color borderColor;
  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: tint.withOpacity(0.44),
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(
              color: borderColor.withOpacity(0.58),
              width: 1.2,
            ),
            boxShadow: AppShadows.md,
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
