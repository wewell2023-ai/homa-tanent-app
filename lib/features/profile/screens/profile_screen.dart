import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../../core/active_building_provider.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/app_button.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/utils/property_access.dart';
import '../../staff/widgets/role_switcher.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final user = auth.resident?.user;
    final buildingId = ref.watch(activeBuildingIdProvider);
    final access = PropertyAccess.fromSession(
      session: auth.resident,
      buildingId: buildingId,
    );

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('Profile')),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            const RoleSwitcher(),
            const SizedBox(height: AppSpacing.lg),
            const FaIcon(
              FontAwesomeIcons.circleUser,
              size: 64,
              color: AppColors.primary,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              user?.name ?? '—',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              user?.email ?? '',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.xl),
            _ProfileSection(
              children: [
                _ProfileRow(
                  icon: FontAwesomeIcons.doorOpen,
                  label: 'My units',
                  onTap: () => context.push(RoutePaths.units),
                ),
                _ProfileRow(
                  icon: FontAwesomeIcons.key,
                  label: 'Request access to a unit',
                  onTap: () => context.push(RoutePaths.requestAccessToUnit),
                ),
                _ProfileRow(
                  icon: FontAwesomeIcons.clipboardList,
                  label: 'My requests',
                  onTap: () => context.push(RoutePaths.myRequests),
                ),
                if (access.canManageHousehold || access.canManageProperty)
                  _ProfileRow(
                    icon: FontAwesomeIcons.userShield,
                    label: 'Access requests',
                    onTap: () => context.push(RoutePaths.accessRequests),
                  ),
                _ProfileRow(
                  icon: FontAwesomeIcons.shield,
                  label: 'Verification documents',
                  onTap: () => context.push(RoutePaths.verifications),
                ),
                _ProfileRow(
                  icon: FontAwesomeIcons.bell,
                  label: 'Notification settings',
                  onTap: () => context.push(RoutePaths.notificationSettings),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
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

class _ProfileSection extends StatelessWidget {
  const _ProfileSection({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(children: children),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({required this.icon, required this.label, this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 14,
      ),
      onPressed: onTap,
      child: Row(
        children: [
          FaIcon(icon, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Text(label)),
          const Icon(
            CupertinoIcons.chevron_right,
            size: 18,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}
