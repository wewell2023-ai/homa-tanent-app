import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design_system/design_system.dart';
import '../../../widgets/app_button.dart';
import '../models/staff_shift_state.dart';
import '../providers/staff_presence_provider.dart';
import '../services/staff_performance_service.dart';
import '../services/staff_shift_service.dart';
import '../widgets/staff_presence_banner.dart';

class StaffShiftScreen extends ConsumerWidget {
  const StaffShiftScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shift = ref.watch(staffShiftProvider);
    final presence = ref.watch(staffPresenceProvider);
    final metricsAsync = ref.watch(staffPerformanceMetricsProvider);

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('Shift')),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            const StaffPresenceBanner(),
            const SizedBox(height: AppSpacing.lg),
            Text('Current status', style: AppTypography.title),
            const SizedBox(height: AppSpacing.sm),
            Text(shift.status.label, style: AppTypography.body),
            if (shift.startTime != null)
              Text(
                'Started: ${shift.startTime!.toLocal()}',
                style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
              ),
            const SizedBox(height: AppSpacing.xl),
            if (shift.status == StaffShiftStatus.offDuty ||
                shift.status == StaffShiftStatus.ended) ...[
              AppButton(
                label: 'Start shift',
                onPressed: () => ref.read(staffShiftProvider.notifier).startShift(),
              ),
            ],
            if (shift.status == StaffShiftStatus.onShift) ...[
              AppButton(
                label: 'Take break',
                variant: AppButtonVariant.secondary,
                onPressed: () => ref.read(staffShiftProvider.notifier).startBreak(),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: 'End shift',
                variant: AppButtonVariant.danger,
                onPressed: () => ref.read(staffShiftProvider.notifier).endShift(),
              ),
            ],
            if (shift.status == StaffShiftStatus.onBreak) ...[
              AppButton(
                label: 'Resume shift',
                onPressed: () => ref.read(staffShiftProvider.notifier).resumeFromBreak(),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: 'End shift',
                variant: AppButtonVariant.danger,
                onPressed: () => ref.read(staffShiftProvider.notifier).endShift(),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            Text('Performance (local)', style: AppTypography.title),
            const SizedBox(height: AppSpacing.sm),
            metricsAsync.when(
              loading: () => const CupertinoActivityIndicator(),
              error: (e, _) => Text(e.toString()),
              data: (m) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Completed tasks: ${m.completedTasks}'),
                  Text('Completed inspections: ${m.completedInspections}'),
                  Text(
                    'Avg completion: ${m.averageCompletionMinutes.round()} min',
                  ),
                  Text('Overdue completions: ${m.overdueCompletionCount}'),
                  Text('Shift hours (tracked): ${m.shiftHours.toStringAsFixed(1)}'),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Assigned building: ${presence.assignedBuildingName ?? '—'}',
              style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
