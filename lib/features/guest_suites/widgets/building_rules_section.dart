import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/debug/trace_ui_error.dart';
import '../../../design_system/design_system.dart';
import '../models/guest_suite.dart';
import '../services/guest_suite_service.dart';

class BuildingRulesSection extends ConsumerWidget {
  const BuildingRulesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final policyAsync = ref.watch(guestSuitePolicyProvider);

    return policyAsync.when(
      loading: () => const Center(child: CupertinoActivityIndicator()),
      error: (error, stackTrace) {
        log401UiTrace(
          'BuildingRulesSection.policy',
          error,
          stackTrace: stackTrace,
        );
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            'Unable to load building booking rules.',
            style: AppTypography.bodySm.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        );
      },
      data: (policy) => _BuildingRulesCard(policy: policy),
    );
  }
}

class _BuildingRulesCard extends StatelessWidget {
  const _BuildingRulesCard({required this.policy});

  final GuestSuitePolicy policy;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Building Rules', style: AppTypography.title),
          const SizedBox(height: 14),
          _RuleRow(label: 'Check-In Time', value: policy.formattedCheckInTime),
          _RuleRow(
            label: 'Check-Out Time',
            value: policy.formattedCheckOutTime,
          ),
          _RuleRow(label: 'Minimum Nights', value: '${policy.minimumNights}'),
          _RuleRow(label: 'Maximum Nights', value: '${policy.maximumNights}'),
          _RuleRow(
            label: 'Advance Booking Window',
            value: '${policy.advanceBookingDays} days',
          ),
          _RuleRow(
            label: 'Cancellation Policy',
            value: policy.cancellationPolicy,
          ),
          _RuleRow(
            label: 'Approval Required',
            value: policy.approvalRequired ? 'Yes' : 'No',
          ),
          _RuleRow(
            label: 'Guest Registration Required',
            value: policy.guestRegistrationRequired ? 'Yes' : 'No',
          ),
          if (policy.notes != null && policy.notes!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              policy.notes!.trim(),
              style: AppTypography.bodySm.copyWith(
                color: AppColors.textSecondary,
                height: 1.35,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RuleRow extends StatelessWidget {
  const _RuleRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: AppTypography.bodySm.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: AppTypography.bodySm.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
