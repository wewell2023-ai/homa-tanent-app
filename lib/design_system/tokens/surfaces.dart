import 'package:flutter/cupertino.dart';

import 'colors.dart';

/// Operational surface hierarchy — calm, card-based layout.
abstract final class AppSurfaces {
  static const Color background = AppColors.background;
  static const Color card = AppColors.surface;
  static const Color elevated = AppColors.surface;
  static const Color muted = AppColors.muted;

  /// Subtle highlight for selected / focused rows.
  static const Color highlighted = Color(0xFFF3F6FA);

  /// Urgent operational attention — use sparingly.
  static const Color critical = Color(0xFFFEF6F4);

  static BoxDecoration cardDecoration({bool elevated = false}) => BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        // Shadows removed for flat card styling.
        boxShadow: null,
      );
}
