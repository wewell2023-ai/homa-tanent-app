import 'package:flutter/cupertino.dart';

import '../design_system/design_system.dart';

enum AppButtonVariant { primary, secondary, accent, danger }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.variant = AppButtonVariant.primary,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final AppButtonVariant variant;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;

    final (background, foreground, showBorder) = switch (variant) {
      AppButtonVariant.primary => (
          AppColors.primary,
          AppColors.primaryForeground,
          false,
        ),
      AppButtonVariant.secondary => (
          AppColors.surface,
          AppColors.primary,
          true,
        ),
      AppButtonVariant.accent => (
          AppColors.accent,
          AppColors.accentForeground,
          false,
        ),
      AppButtonVariant.danger => (
          AppColors.danger,
          CupertinoColors.white,
          false,
        ),
    };

    return SizedBox(
      width: double.infinity,
      height: 50,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        onPressed: enabled ? onPressed : null,
        child: Container(
          height: 50,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: enabled ? background : background.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: showBorder ? Border.all(color: AppColors.border) : null,
            boxShadow: showBorder ? null : AppShadows.sm,
          ),
          child: isLoading
              ? CupertinoActivityIndicator(color: foreground)
              : Text(
                  label,
                  style: AppTypography.title.copyWith(
                    color: foreground,
                    fontSize: 16,
                  ),
                ),
        ),
      ),
    );
  }
}
