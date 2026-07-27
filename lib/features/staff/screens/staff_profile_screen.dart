import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/app_button.dart';
import '../widgets/role_switcher.dart';

class StaffProfileScreen extends ConsumerWidget {
  const StaffProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final user = auth.resident?.user;
    final staffBuilding = auth.resident?.staffBuildings.firstOrNull;

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('Profile')),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            const RoleSwitcher(),
            const SizedBox(height: AppSpacing.lg),
            Text(
              user?.name ?? '—',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              user?.email ?? '',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            if (staffBuilding != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text('Building: ${staffBuilding.name}'),
              Text('Staff role: ${staffBuilding.staffRole}'),
            ],
            const SizedBox(height: AppSpacing.xl),
            _LinkRow(
              label: 'My day',
              onTap: () => context.push(RoutePaths.staffMyDay),
            ),
            _LinkRow(
              label: 'Shift tracking',
              onTap: () => context.push(RoutePaths.staffShift),
            ),
            _LinkRow(
              label: 'Field photos',
              onTap: () => context.push(RoutePaths.staffPhotos),
            ),
            _LinkRow(
              label: 'Contractors',
              onTap: () => context.push(RoutePaths.staffContractors),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: 'Sign out',
              variant: AppButtonVariant.danger,
              isLoading: auth.isLoading,
              onPressed: auth.isLoading
                  ? null
                  : () => ref.read(authProvider.notifier).logout(),
            ),
          ],
        ),
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      onPressed: onTap,
      child: Row(
        children: [
          Expanded(child: Text(label)),
          const Icon(CupertinoIcons.chevron_right, size: 16),
        ],
      ),
    );
  }
}
