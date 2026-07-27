import 'package:flutter/cupertino.dart';

import '../design_system/tokens/colors.dart';

export '../design_system/design_system.dart';

/// Backward-compatible theme entry point.
abstract final class AppTheme {
  static CupertinoThemeData cupertinoTheme() {
    return const CupertinoThemeData(
      primaryColor: AppColors.primary,
      scaffoldBackgroundColor: AppColors.background,
      barBackgroundColor: AppColors.surface,
      textTheme: CupertinoTextThemeData(
        primaryColor: AppColors.textPrimary,
        textStyle: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 15,
        ),
      ),
    );
  }
}
