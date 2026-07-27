import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/roles/app_role.dart';
import '../../../core/roles/app_role_provider.dart';
import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';

class RoleSwitcher extends ConsumerWidget {
  /// Shell-only mode switcher; it does not grant or revoke resident access.
  const RoleSwitcher({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final available = ref.watch(availableRolesProvider);
    if (available.length <= 1) return const SizedBox.shrink();

    final current = ref.watch(appRoleProvider);

    return Container(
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
          Text(
            'Current mode',
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const Spacer(),
          CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () => _showPicker(context, ref, available, current),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  current.label,
                  style: AppTypography.label.copyWith(color: AppColors.primary),
                ),
                const Icon(
                  CupertinoIcons.chevron_down,
                  size: 14,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showPicker(
    BuildContext context,
    WidgetRef ref,
    List<AppRole> available,
    AppRole current,
  ) {
    showCupertinoModalPopup<void>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('Switch mode'),
        actions: [
          for (final role in available)
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.pop(context);
                _switchRole(context, ref, role);
              },
              child: Text(
                role == current ? '${role.label} (current)' : role.label,
              ),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ),
    );
  }

  Future<void> _switchRole(
    BuildContext context,
    WidgetRef ref,
    AppRole role,
  ) async {
    await ref.read(appRoleProvider.notifier).setRole(role);
    if (!context.mounted) return;

    switch (role) {
      case AppRole.resident:
        context.go(RoutePaths.home);
      case AppRole.staff:
        context.go(RoutePaths.staffHome);
      case AppRole.manager:
        context.go(RoutePaths.managerHome);
    }
  }
}
