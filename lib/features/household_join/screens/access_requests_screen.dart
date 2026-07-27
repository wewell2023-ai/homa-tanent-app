import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/active_building_provider.dart';
import '../../../core/theme.dart';
import '../../../design_system/design_system.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/empty_state.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/unit_claim_request.dart';
import '../providers/unit_claim_providers.dart';
import '../services/unit_claim_service.dart';

class AccessRequestsScreen extends ConsumerStatefulWidget {
  const AccessRequestsScreen({super.key});

  @override
  ConsumerState<AccessRequestsScreen> createState() =>
      _AccessRequestsScreenState();
}

class _AccessRequestsScreenState extends ConsumerState<AccessRequestsScreen> {
  String? _busyClaimId;

  Future<void> _refresh(String? buildingId) async {
    if (buildingId != null && buildingId.isNotEmpty) {
      ref.invalidate(pendingUnitClaimsProvider(buildingId));
      ref.invalidate(recentUnitClaimsProvider(buildingId));
      await Future.wait([
        ref.read(pendingUnitClaimsProvider(buildingId).future),
        ref.read(recentUnitClaimsProvider(buildingId).future),
      ]);
    }
  }

  Future<void> _approve(UnitClaimRequest claim, String? buildingId) async {
    setState(() => _busyClaimId = claim.id);
    try {
      await ref.read(unitClaimServiceProvider).approve(claim.id);
      await _refresh(buildingId);
    } finally {
      if (mounted) setState(() => _busyClaimId = null);
    }
  }

  Future<void> _reject(UnitClaimRequest claim, String? buildingId) async {
    setState(() => _busyClaimId = claim.id);
    try {
      await ref.read(unitClaimServiceProvider).reject(claim.id);
      await _refresh(buildingId);
    } finally {
      if (mounted) setState(() => _busyClaimId = null);
    }
  }

  Future<void> _requestDocuments(
    UnitClaimRequest claim,
    String? buildingId,
  ) async {
    setState(() => _busyClaimId = claim.id);
    try {
      await ref
          .read(unitClaimServiceProvider)
          .requestDocuments(
            claim.id,
            notes: 'Please upload the missing proof documents.',
          );
      await _refresh(buildingId);
    } finally {
      if (mounted) setState(() => _busyClaimId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final session = auth.resident;
    final activeBuildingId = ref.watch(activeBuildingIdProvider);
    final buildingId =
        activeBuildingId ??
        (session?.residentBuildings.isNotEmpty == true
            ? session!.residentBuildings.first.id
            : null);

    final pendingAsync = buildingId == null
        ? null
        : ref.watch(pendingUnitClaimsProvider(buildingId));
    final recentAsync = buildingId == null
        ? null
        : ref.watch(recentUnitClaimsProvider(buildingId));

    final pending = pendingAsync?.valueOrNull ?? const <UnitClaimRequest>[];
    final recent = recentAsync?.valueOrNull ?? const <UnitClaimRequest>[];
    final isLoading =
        (((pendingAsync?.isLoading ?? false) &&
            !(pendingAsync?.hasValue ?? false)) ||
        ((recentAsync?.isLoading ?? false) &&
            !(recentAsync?.hasValue ?? false)));

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Access requests'),
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => context.pop(),
          child: const Icon(CupertinoIcons.back),
        ),
      ),
      child: SafeArea(
        child: isLoading
            ? const Center(child: CupertinoActivityIndicator())
            : buildingId == null
            ? const EmptyState(
                title: 'Choose a building first',
                message: 'Select a building before you review access requests.',
              )
            : ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  if (pending.isEmpty && recent.isEmpty)
                    const EmptyState(
                      title: 'No access requests right now.',
                      message:
                          'When someone requests access to a unit, it will appear here.',
                    ),
                  if (pending.isNotEmpty) ...[
                    const _SectionHeader(title: 'Pending'),
                    const SizedBox(height: AppSpacing.md),
                    for (var i = 0; i < pending.length; i++) ...[
                      _AccessRequestCard(
                        request: pending[i],
                        busyClaimId: _busyClaimId,
                        onApprove: () => _approve(pending[i], buildingId),
                        onReject: () => _reject(pending[i], buildingId),
                        onRequestDocuments: () =>
                            _requestDocuments(pending[i], buildingId),
                      ),
                      if (i != pending.length - 1)
                        const SizedBox(height: AppSpacing.sm),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                  ],
                  if (recent.isNotEmpty) ...[
                    const _SectionHeader(title: 'Recent'),
                    const SizedBox(height: AppSpacing.md),
                    for (var i = 0; i < recent.length; i++) ...[
                      _AccessRequestCard(
                        request: recent[i],
                        busyClaimId: null,
                        onApprove: null,
                        onReject: null,
                        onRequestDocuments: null,
                        showActions: false,
                      ),
                      if (i != recent.length - 1)
                        const SizedBox(height: AppSpacing.sm),
                    ],
                  ],
                ],
              ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: AppTypography.sectionTitle.copyWith(
        color: AppColors.textPrimary,
        fontSize: 22,
      ),
    );
  }
}

class _AccessRequestCard extends StatelessWidget {
  const _AccessRequestCard({
    required this.request,
    required this.busyClaimId,
    required this.onApprove,
    required this.onReject,
    required this.onRequestDocuments,
    this.showActions = true,
  });

  final UnitClaimRequest request;
  final String? busyClaimId;
  final VoidCallback? onApprove;
  final VoidCallback? onReject;
  final VoidCallback? onRequestDocuments;
  final bool showActions;

  @override
  Widget build(BuildContext context) {
    final busy = busyClaimId == request.id;
    final proofMissing = !request.hasProof;
    final submittedAt = _formatDateTime(request.createdAt);
    final nextAction = switch (request.status.toLowerCase()) {
      'pending' => 'Waiting for review',
      'approved' => 'Approved',
      'rejected' => 'Rejected',
      'revoked' => 'Revoked',
      'expired' => 'Expired',
      _ => 'In progress',
    };

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.primary.withValues(alpha: 0.10),
                child: const Icon(
                  CupertinoIcons.shield_lefthalf_fill,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.requesterName ??
                          request.requesterEmail ??
                          'Requester',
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
          _MetaRow(label: 'Role', value: request.requestedRoleLabel),
          _MetaRow(label: 'Relationship', value: request.relationshipLabel),
          _MetaRow(label: 'Proof', value: request.proofStatusLabel),
          _MetaRow(label: 'Submitted', value: submittedAt),
          _MetaRow(label: 'Next', value: nextAction),
          if ((request.approvalSource ?? '').isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Source: ${request.approvalSource!.replaceAll('_', ' ')}',
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
          if ((request.reviewNotes ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              request.reviewNotes!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.secondary.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
          if (showActions) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: busy ? 'Working…' : 'Reject',
                    variant: AppButtonVariant.secondary,
                    isLoading: busy,
                    onPressed: busy ? null : onReject,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppButton(
                    label: busy ? 'Working…' : 'Approve',
                    isLoading: busy,
                    onPressed: busy ? null : onApprove,
                  ),
                ),
              ],
            ),
            if (proofMissing) ...[
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: busy ? 'Working…' : 'Ask for document',
                variant: AppButtonVariant.secondary,
                isLoading: busy,
                onPressed: busy ? null : onRequestDocuments,
              ),
            ],
          ],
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
            width: 88,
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
