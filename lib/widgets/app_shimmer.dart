import 'package:flutter/cupertino.dart';
import 'package:shimmer/shimmer.dart';

import '../design_system/design_system.dart';

/// Shared shimmer colors aligned with the app design system.
abstract final class AppShimmer {
  static const Color baseColor = AppColors.muted;
  static const Color highlightColor = Color(0xFFFFFFFF);
  static const Color blockColor = Color(0xFFE8ECF0);

  static const Duration period = Duration(milliseconds: 1100);

  static Widget wrap({required Widget child}) {
    return Shimmer.fromColors(
      baseColor: baseColor,
      highlightColor: highlightColor,
      period: period,
      child: child,
    );
  }

  static Widget box({
    double? width,
    double height = 14,
    double radius = AppRadius.sm,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: blockColor,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
