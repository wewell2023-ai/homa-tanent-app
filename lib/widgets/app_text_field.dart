import 'package:flutter/cupertino.dart';

import '../design_system/design_system.dart';

class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.controller,
    required this.label,
    this.placeholder,
    this.keyboardType = TextInputType.text,
    this.obscureText = false,
    this.autocorrect = true,
    this.textInputAction,
    this.errorText,
    this.prefix,
    this.onSubmitted,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final String? placeholder;
  final TextInputType keyboardType;
  final bool obscureText;
  final bool autocorrect;
  final TextInputAction? textInputAction;
  final String? errorText;
  final Widget? prefix;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.label.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.sm),
        CupertinoTextField(
          controller: controller,
          placeholder: placeholder ?? label,
          keyboardType: keyboardType,
          obscureText: obscureText,
          autocorrect: autocorrect,
          textInputAction: textInputAction,
          onSubmitted: onSubmitted,
          onChanged: onChanged,
          style: AppTypography.body.copyWith(color: AppColors.textPrimary),
          placeholderStyle: AppTypography.body.copyWith(
            color: AppColors.textSecondary.withValues(alpha: 0.7),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 14,
          ),
          prefix: prefix,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: errorText != null ? AppColors.danger : AppColors.border,
            ),
            boxShadow: AppShadows.sm,
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            errorText!,
            style: AppTypography.bodySm.copyWith(color: AppColors.danger),
          ),
        ],
      ],
    );
  }
}
