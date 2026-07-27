import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../../design_system/design_system.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/household_permission_model.dart';
import '../providers/household_providers.dart';
import '../services/household_service.dart';
import '../utils/household_ui_context.dart';
import '../widgets/household_permission_switch_group.dart';
import '../widgets/occupancy_lifecycle_badge.dart';

class HouseholdMemberPermissionsScreen extends ConsumerStatefulWidget {
  const HouseholdMemberPermissionsScreen({
    super.key,
    required this.unitId,
    required this.memberId,
  });

  final String unitId;
  final String memberId;

  @override
  ConsumerState<HouseholdMemberPermissionsScreen> createState() =>
      _HouseholdMemberPermissionsScreenState();
}

class _HouseholdMemberPermissionsScreenState
    extends ConsumerState<HouseholdMemberPermissionsScreen> {
  final Map<String, bool> _values = {};
  bool _hydrated = false;

  void _hydrateDefaults() {
    if (_hydrated) return;
    for (final group in householdPermissionCatalog) {
      for (final entry in group.entries) {
        _values.putIfAbsent(
          entry.key,
          () => _defaultGrantedKeys.contains(entry.key),
        );
      }
    }
    _hydrated = true;
  }

  static const Set<String> _defaultGrantedKeys = {
    'services.amenities.reserve',
    'services.guest_suite.reserve',
    'services.visitor_parking.reserve',
    'services.packages.view',
    'services.maintenance.create',
    'community.post',
    'community.comment',
    'documents.household.upload',
  };

  @override
  Widget build(BuildContext context) {
    final membersAsync = ref.watch(householdMembersProvider(widget.unitId));
    final session = ref.watch(authProvider).resident;

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Member permissions'),
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => context.pop(),
          child: const Icon(CupertinoIcons.back),
        ),
      ),
      child: SafeArea(
        child: membersAsync.when(
          loading: () => const LoadingIndicator(
            variant: LoadingVariant.skeletonList,
            skeletonRows: 4,
          ),
          error: (error, _) => ErrorState(
            message: error.toString(),
            onRetry: () =>
                ref.invalidate(householdMembersProvider(widget.unitId)),
          ),
          data: (members) {
            final matches = members
                .where((member) => member.userId == widget.memberId)
                .toList();
            final selected = matches.isNotEmpty
                ? matches.first
                : HouseholdMember(
                    id: '',
                    userId: widget.memberId,
                    unitId: widget.unitId,
                    role: '',
                    isHouseholdManager: false,
                    householdMemberRole: 'member',
                    status: '',
                  );

            final ui = HouseholdUiContext.fromSession(
              unitId: widget.unitId,
              members: members,
              resident: session,
            );
            _hydrateDefaults();

            final canEdit =
                matches.isNotEmpty &&
                ui.canManageHousehold &&
                selected.userId.isNotEmpty &&
                selected.userId != ui.currentUserId &&
                selected.userId != ui.currentPropertyOwner?.id;

            return ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                _HeaderCard(
                  title: selected.userName ?? selected.userEmail ?? 'Member',
                  subtitle: selected.isHouseholdManager
                      ? 'Household Manager'
                      : 'Household Member',
                  details: [
                    if (selected.userEmail != null)
                      'Email: ${selected.userEmail}',
                    'Status: ${selected.lifecycleLabel}',
                    if (selected.residentRole != null)
                      'Resident role: ${selected.residentRole}',
                    if (selected.termType != null) 'Term: ${selected.termType}',
                    if (selected.occupancyStartDate != null)
                      'Access starts: ${selected.occupancyStartDate}',
                    if (selected.occupancyEndDate != null)
                      'Access ends: ${selected.occupancyEndDate}',
                    if (selected.occupancyExpiringInDays != null)
                      'Expires in ${selected.occupancyExpiringInDays} days',
                  ],
                  badge: OccupancyLifecycleBadge(
                    lifecycleStatus:
                        selected.lifecycleStatus ?? selected.status,
                    isOperational: selected.isOperational,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                const _ReadOnlyBanner(),
                const SizedBox(height: AppSpacing.lg),
                for (final group in householdPermissionCatalog)
                  HouseholdPermissionSwitchGroup(
                    group: group,
                    values: _values,
                    enabled: false,
                    readOnlyMessage: group.entries.isEmpty
                        ? 'Household permissions are not exposed by the current API.'
                        : null,
                    onChanged: (permission, value) {},
                  ),
                const SizedBox(height: AppSpacing.sm),
                AppButton(label: 'Save changes', onPressed: null),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  canEdit
                      ? 'This member is eligible for permission edits, but the backend write API is not yet exposed.'
                      : 'Editing is read-only for this member on the current API.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({
    required this.title,
    required this.subtitle,
    required this.details,
    this.badge,
  });

  final String title;
  final String subtitle;
  final List<String> details;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              badge ?? const SizedBox.shrink(),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final detail in details)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Text(
                detail,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ReadOnlyBanner extends StatelessWidget {
  const _ReadOnlyBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: CupertinoColors.systemYellow.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: CupertinoColors.systemYellow.withValues(alpha: 0.25),
        ),
      ),
      child: const Text(
        'Permission editing is read-only for now. The backend delegation catalog is not exposed as an API yet.',
        style: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 13,
          height: 1.35,
        ),
      ),
    );
  }
}
