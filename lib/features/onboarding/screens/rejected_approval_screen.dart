import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/signed_in_account_bar.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/resident_session.dart';
import '../utils/unit_claim_flow.dart';

class RejectedApprovalScreen extends ConsumerStatefulWidget {
  const RejectedApprovalScreen({super.key});

  @override
  ConsumerState<RejectedApprovalScreen> createState() =>
      _RejectedApprovalScreenState();
}

class _RejectedApprovalScreenState
    extends ConsumerState<RejectedApprovalScreen> {
  bool _isResubmitting = false;
  String? _error;

  String _formatDateTime(DateTime? value) {
    if (value == null) return '—';
    const months = [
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
    ];
    final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
    final minute = value.minute.toString().padLeft(2, '0');
    final period = value.hour >= 12 ? 'PM' : 'AM';
    return '${months[value.month - 1]} ${value.day}, ${value.year} $hour:$minute $period';
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTypography.bodySm.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppTypography.bodySm.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  ClaimSummary? _currentClaim(ResidentSession? session) {
    return session?.latestClaim ??
        session?.pendingClaims.firstOrNull?.toSummary();
  }

  Future<void> _resubmitDocuments(ClaimSummary? claim) async {
    if (claim == null || claim.unitId == null || claim.unitId!.isEmpty) {
      setState(() {
        _error = 'We could not find your unit details. Please try again later.';
      });
      return;
    }

    setState(() {
      _isResubmitting = true;
      _error = null;
    });

    try {
      final completed = await resubmitClaimVerification(
        context: context,
        ref: ref,
        claim: claim,
      );
      if (!completed) return;
      if (!mounted) return;
      context.go(RoutePaths.pendingApproval);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = userFacingClaimErrorMessage(e));
    } finally {
      if (mounted) setState(() => _isResubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authProvider).resident;
    final claim = _currentClaim(session);

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Request declined'),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            const SignedInAccountBar(),
            const SizedBox(height: AppSpacing.lg),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    CupertinoIcons.exclamationmark_shield_fill,
                    size: 44,
                    color: CupertinoColors.systemRed,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Request Declined',
                    style: AppTypography.sectionTitle.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Your residency verification request could not be approved.',
                    style: AppTypography.secondary.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if ((claim?.rejectionReason ?? '').isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Reason:',
                      style: AppTypography.bodySm.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      claim!.rejectionReason!,
                      style: AppTypography.secondary.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Request Details',
                    style: AppTypography.title.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _infoRow('Building', claim?.buildingName ?? '—'),
                  _infoRow('Unit', claim?.unitNumber ?? '—'),
                  _infoRow('Role', switch ((claim?.requestedRole ?? '')
                      .toLowerCase()) {
                    'owner' => 'Owner',
                    'tenant' => 'Tenant',
                    'resident' => 'Resident',
                    _ => claim?.requestedRole ?? '—',
                  }),
                  _infoRow('Request Date', _formatDateTime(claim?.submittedAt)),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (_error != null) ...[
              Text(
                _error!,
                style: AppTypography.bodySm.copyWith(
                  color: CupertinoColors.systemRed,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            AppButton(
              label: _isResubmitting
                  ? 'Opening upload…'
                  : 'Upload documents again',
              isLoading: _isResubmitting,
              onPressed: _isResubmitting
                  ? null
                  : () => _resubmitDocuments(claim),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: 'Submit New Request',
              variant: AppButtonVariant.secondary,
              onPressed: () => context.go(RoutePaths.joinBuilding),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: 'Contact Management',
              variant: AppButtonVariant.secondary,
              onPressed: () => context.push(RoutePaths.serviceCenter),
            ),
          ],
        ),
      ),
    );
  }
}
