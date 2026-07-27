import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme.dart';
import '../features/auth/models/auth_session.dart';
import '../features/auth/providers/auth_provider.dart';

/// Shows who is signed in and lets the user sign out during onboarding flows.
class SignedInAccountBar extends ConsumerWidget {
  const SignedInAccountBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final user = auth.resident?.user;
    if (user == null) return const SizedBox.shrink();

    final signingOut = auth.status == AuthStatus.loading;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(
            CupertinoIcons.person_circle,
            color: AppColors.textSecondary,
            size: 22,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  user.email,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: signingOut
                ? null
                : () => ref.read(authProvider.notifier).logout(),
            child: signingOut
                ? const CupertinoActivityIndicator()
                : const Text(
                    'Sign out',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.accent,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
