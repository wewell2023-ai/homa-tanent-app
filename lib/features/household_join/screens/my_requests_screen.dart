import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/empty_state.dart';
import '../../home/widgets/home_section_header.dart';
import '../models/household_join_request.dart';
import '../models/unit_claim_request.dart';
import '../providers/household_join_providers.dart';
import '../providers/unit_claim_providers.dart';

class MyRequestsScreen extends ConsumerWidget {
  const MyRequestsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unitClaimsAsync = ref.watch(myUnitClaimsProvider);
    final householdJoinAsync = ref.watch(myHouseholdJoinRequestProvider);

    final unitClaims =
        unitClaimsAsync.valueOrNull ?? const <UnitClaimRequest>[];
    final householdJoin = householdJoinAsync.valueOrNull;
    final isLoading =
        unitClaimsAsync.isLoading && !unitClaimsAsync.hasValue ||
        householdJoinAsync.isLoading && !householdJoinAsync.hasValue;

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('My requests'),
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => context.pop(),
          child: const Icon(CupertinoIcons.back),
        ),
      ),
      child: SafeArea(
        child: isLoading
            ? const Center(child: CupertinoActivityIndicator())
            : ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  AppButton(
                    label: 'Request access to a unit',
                    variant: AppButtonVariant.secondary,
                    onPressed: () =>
                        context.push(RoutePaths.requestAccessToUnit),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (unitClaims.isEmpty && householdJoin == null)
                    EmptyState(
                      title: 'No requests yet',
                      message:
                          'When you request access or ask to join a household, the status will appear here.',
                      actionLabel: 'Request access to a unit',
                      onAction: () =>
                          context.push(RoutePaths.requestAccessToUnit),
                    ),
                  if (unitClaims.isNotEmpty) ...[
                    const HomeSectionHeader(
                      title: 'Unit access',
                      icon: CupertinoIcons.shield_lefthalf_fill,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    for (var i = 0; i < unitClaims.length; i++) ...[
                      _UnitClaimRequestSummaryCard(claim: unitClaims[i]),
                      if (i != unitClaims.length - 1)
                        const SizedBox(height: AppSpacing.sm),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                  ],
                  if (householdJoin != null) ...[
                    const HomeSectionHeader(
                      title: 'Household requests',
                      icon: CupertinoIcons.person_2_fill,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _HouseholdJoinRequestSummaryCard(request: householdJoin),
                  ],
                ],
              ),
      ),
    );
  }
}

class _UnitClaimRequestSummaryCard extends StatelessWidget {
  const _UnitClaimRequestSummaryCard({required this.claim});

  final UnitClaimRequest claim;

  @override
  Widget build(BuildContext context) {
    final submittedAt = _formatDateTime(claim.createdAt);
    final nextAction = switch (claim.status.toLowerCase()) {
      'pending' => 'Waiting for review',
      'approved' => 'Ready for the next step',
      'rejected' => 'Review the feedback and try again',
      'revoked' => 'Request revoked',
      'expired' => 'Request expired',
      _ => 'In progress',
    };

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      claim.unitNumber == null || claim.unitNumber!.isEmpty
                          ? 'Unit access request'
                          : 'Unit ${claim.unitNumber}',
                      style: AppTypography.title.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      claim.buildingName ?? 'Building',
                      style: AppTypography.secondary.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              _StatusPill(label: claim.status.replaceAll('_', ' ')),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _MetaRow(label: 'Role', value: claim.requestedRoleLabel),
          _MetaRow(label: 'Relationship', value: claim.relationshipLabel),
          _MetaRow(label: 'Proof', value: claim.proofStatusLabel),
          _MetaRow(label: 'Submitted', value: submittedAt),
          _MetaRow(label: 'Next', value: nextAction),
        ],
      ),
    );
  }
}

class _HouseholdJoinRequestSummaryCard extends StatelessWidget {
  const _HouseholdJoinRequestSummaryCard({required this.request});

  final HouseholdJoinRequest request;

  @override
  Widget build(BuildContext context) {
    final submittedAt = _formatDateTime(request.requestedAt);
    final nextAction = switch (request.status) {
      'pending' => 'Waiting for review',
      'waiting_for_invite_accept' => 'Waiting for invitation acceptance',
      'verified' => 'Joined',
      'rejected' => 'Review the feedback and try again',
      'expired' => 'Request expired',
      'cancelled' => 'Cancelled',
      _ => 'In progress',
    };

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.requesterName ??
                          request.requesterEmail ??
                          'Household request',
                      style: AppTypography.title.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (request.buildingName != null &&
                            request.buildingName!.isNotEmpty)
                          request.buildingName!,
                        if (request.unitNumber != null &&
                            request.unitNumber!.isNotEmpty)
                          'Unit ${request.unitNumber}',
                      ].join(' · '),
                      style: AppTypography.secondary.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              _StatusPill(label: request.status.replaceAll('_', ' ')),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _MetaRow(
            label: 'Role',
            value: HouseholdJoinRequest.roleLabel(request.requestedRole),
          ),
          _MetaRow(label: 'Submitted', value: submittedAt),
          _MetaRow(label: 'Next', value: nextAction),
        ],
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
            width: 82,
            child: Text(
              label,
              style: AppTypography.secondary.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTypography.body.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _formatDateTime(String? raw) {
  final value = DateTime.tryParse(raw ?? '')?.toLocal();
  if (value == null) return '—';
  final month = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ][value.month - 1];
  final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
  final minute = value.minute.toString().padLeft(2, '0');
  final period = value.hour >= 12 ? 'PM' : 'AM';
  return '$month ${value.day}, ${value.year} $hour:$minute $period';
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: AppTypography.caption.copyWith(
          color: AppColors.primary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
