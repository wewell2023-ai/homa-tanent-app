import 'package:flutter/cupertino.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../design_system/design_system.dart';

enum SocialAuthProvider { google, apple }

class SocialAuthButton extends StatelessWidget {
  const SocialAuthButton({
    super.key,
    required this.provider,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  });

  final SocialAuthProvider provider;
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final isApple = provider == SocialAuthProvider.apple;
    final enabled = onPressed != null && !isLoading;
    final background = isApple ? const Color(0xFF111318) : AppColors.surface;
    final foreground = isApple ? CupertinoColors.white : AppColors.textPrimary;

    return SizedBox(
      height: 52,
      width: double.infinity,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        onPressed: enabled ? onPressed : null,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 160),
          opacity: enabled ? 1 : 0.55,
          child: Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: isApple ? null : Border.all(color: AppColors.border),
              boxShadow: isApple ? AppShadows.sm : null,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: FaIcon(
                    isApple ? FontAwesomeIcons.apple : FontAwesomeIcons.google,
                    size: 20,
                    color: isApple
                        ? CupertinoColors.white
                        : const Color(0xFF4285F4),
                  ),
                ),
                if (isLoading)
                  CupertinoActivityIndicator(color: foreground)
                else
                  Text(
                    label,
                    style: AppTypography.title.copyWith(
                      color: foreground,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
