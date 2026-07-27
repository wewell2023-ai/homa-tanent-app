import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show LinearProgressIndicator;

import '../../../design_system/design_system.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/status_chip.dart';
import '../models/move_checklist_item.dart';
import '../models/move_models.dart';
import '../utils/move_helpers.dart';

class MoveWorkflowHeader extends StatelessWidget {
  const MoveWorkflowHeader({
    super.key,
    required this.workflow,
    required this.onChanged,
  });

  final String workflow;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Move Center',
          style: AppTypography.title.copyWith(
            fontWeight: FontWeight.w800,
            fontSize: 22,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Operational coordination for your move — not a maintenance request.',
          style: AppTypography.caption.copyWith(
            color: AppColors.textSecondary,
            height: 1.35,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          width: double.infinity,
          child: CupertinoSlidingSegmentedControl<String>(
            groupValue: workflow,
            children: const {
              'move_in': Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('Move-In'),
              ),
              'move_out': Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('Move-Out'),
              ),
            },
            onValueChanged: (value) {
              if (value != null) onChanged(value);
            },
          ),
        ),
      ],
    );
  }
}

class MoveSubmitWorkflowCard extends StatelessWidget {
  const MoveSubmitWorkflowCard({
    super.key,
    required this.workflow,
    required this.unitNumber,
    required this.requestedDateLabel,
    required this.elevatorRequested,
    required this.notesController,
    required this.submitting,
    required this.error,
    required this.onPickDate,
    required this.onElevatorChanged,
    required this.onSubmit,
  });

  final String workflow;
  final String unitNumber;
  final String requestedDateLabel;
  final bool elevatorRequested;
  final TextEditingController notesController;
  final bool submitting;
  final String? error;
  final VoidCallback onPickDate;
  final ValueChanged<bool> onElevatorChanged;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final title = workflow == 'move_in' ? 'Start Move-In' : 'Start Move-Out';

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: AppTypography.label),
          const SizedBox(height: 4),
          Text(
            'Unit $unitNumber',
            style: AppTypography.bodySm.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          _MoveDetailRow(
            label: 'Move date',
            value: requestedDateLabel,
            onTap: onPickDate,
          ),
          const SizedBox(height: AppSpacing.sm),
          _MoveDetailRow(
            label: 'Elevator booking',
            value: elevatorRequested ? 'Requested' : 'Not requested',
            trailing: CupertinoSwitch(
              value: elevatorRequested,
              onChanged: onElevatorChanged,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          CupertinoTextField(
            controller: notesController,
            placeholder: 'Notes for concierge & property management',
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.muted,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
          ),
          if (error != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              error!,
              style: AppTypography.caption.copyWith(
                color: CupertinoColors.systemRed,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: submitting ? 'Submitting…' : 'Submit coordination request',
            onPressed: submitting ? null : onSubmit,
          ),
        ],
      ),
    );
  }
}

class MoveRequestWorkflowCard extends StatelessWidget {
  const MoveRequestWorkflowCard({
    super.key,
    required this.move,
    required this.onCancel,
  });

  final ResidentMoveRequest move;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final progress = moveChecklistProgress(move.parsedChecklist);

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      move.moveTypeLabel,
                      style: AppTypography.title.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (move.unitNumber != null)
                      Text(
                        'Unit ${move.unitNumber}',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              StatusChip(status: move.status),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          MoveStatusTimeline(status: move.status),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              MoveMetaChip(
                label: 'Requested',
                value: formatMoveDate(move.requestedDate),
              ),
              MoveMetaChip(
                label: 'Approval',
                value: moveApprovalStateLabel(move),
              ),
              MoveMetaChip(
                label: 'Elevator',
                value: move.elevatorReservationRequested
                    ? 'Requested'
                    : 'Not requested',
              ),
              if (move.scheduledDate != null)
                MoveMetaChip(
                  label: 'Scheduled',
                  value: formatMoveDate(move.scheduledDate),
                ),
            ],
          ),
          if (progress.total > 0) ...[
            const SizedBox(height: AppSpacing.md),
            MoveChecklistProgressBar(
              completed: progress.completed,
              total: progress.total,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          if (move.moveType == 'move_in')
            MoveInChecklistPreview(checklist: move.parsedChecklist)
          else
            MoveOutReadinessPanel(move: move),
          if (move.residentNotes != null &&
              move.residentNotes!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Text('Notes', style: AppTypography.label),
            const SizedBox(height: 4),
            Text(
              move.residentNotes!,
              style: AppTypography.bodySm.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
          if (move.rejectionReason != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              move.rejectionReason!,
              style: AppTypography.caption.copyWith(
                color: CupertinoColors.systemRed,
              ),
            ),
          ],
          if (onCancel != null) ...[
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: 'Cancel request',
              variant: AppButtonVariant.secondary,
              onPressed: onCancel,
            ),
          ],
        ],
      ),
    );
  }
}

class MoveStatusTimeline extends StatelessWidget {
  const MoveStatusTimeline({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    const steps = [
      ('pending', 'Submitted'),
      ('under_review', 'Under Review'),
      ('approved', 'Approved'),
      ('scheduled', 'Scheduled'),
      ('completed', 'Completed'),
    ];

    final currentIndex = switch (status) {
      'rejected' || 'cancelled' => -1,
      'pending' => 0,
      'under_review' => 1,
      'approved' => 2,
      'scheduled' => 3,
      'completed' => 4,
      _ => 0,
    };

    if (status == 'rejected' || status == 'cancelled') {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: CupertinoColors.systemRed.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: Text(
          moveStatusLabel(status),
          style: AppTypography.label.copyWith(
            color: CupertinoColors.systemRed,
          ),
        ),
      );
    }

    return Row(
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          Expanded(
            child: Column(
              children: [
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i <= currentIndex
                        ? AppColors.primary
                        : AppColors.border,
                  ),
                  child: i < currentIndex
                      ? const Icon(
                          CupertinoIcons.check_mark,
                          size: 10,
                          color: CupertinoColors.white,
                        )
                      : null,
                ),
                const SizedBox(height: 6),
                Text(
                  steps[i].$2,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: AppTypography.caption.copyWith(
                    fontSize: 10,
                    color: i <= currentIndex
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                    fontWeight: i == currentIndex
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          if (i != steps.length - 1)
            Container(
              width: 8,
              height: 2,
              margin: const EdgeInsets.only(bottom: 22),
              color: i < currentIndex ? AppColors.primary : AppColors.border,
            ),
        ],
      ],
    );
  }
}

class MoveChecklistProgressBar extends StatelessWidget {
  const MoveChecklistProgressBar({
    super.key,
    required this.completed,
    required this.total,
  });

  final int completed;
  final int total;

  @override
  Widget build(BuildContext context) {
    final ratio = total == 0 ? 0.0 : completed / total;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Checklist progress', style: AppTypography.label),
            Text(
              '$completed / $total completed',
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            minHeight: 8,
            value: ratio,
            backgroundColor: AppColors.muted,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }
}

class MoveInChecklistPreview extends StatelessWidget {
  const MoveInChecklistPreview({super.key, required this.checklist});

  final List<MoveChecklistItem> checklist;

  @override
  Widget build(BuildContext context) {
    final items = moveInPreviewItems(checklist);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Operational checklist', style: AppTypography.label),
        const SizedBox(height: AppSpacing.sm),
        ...items.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: MoveReadinessRow(
              label: item.label,
              state: checklistItemStateLabel(item.status),
            ),
          ),
        ),
      ],
    );
  }
}

class MoveOutReadinessPanel extends StatelessWidget {
  const MoveOutReadinessPanel({super.key, required this.move});

  final ResidentMoveRequest move;

  @override
  Widget build(BuildContext context) {
    final items = moveOutReadinessItems(move);
    final ready = moveOutIsReady(move);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: ready
                ? CupertinoColors.systemGreen.withValues(alpha: 0.08)
                : CupertinoColors.systemOrange.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(AppRadius.sm),
            border: Border.all(
              color: ready
                  ? CupertinoColors.systemGreen.withValues(alpha: 0.2)
                  : CupertinoColors.systemOrange.withValues(alpha: 0.2),
            ),
          ),
          child: Text(
            ready ? 'Ready for Move-Out' : 'Action Required',
            style: AppTypography.label.copyWith(
              color: ready
                  ? CupertinoColors.systemGreen
                  : CupertinoColors.systemOrange,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        ...items.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: MoveReadinessRow(label: item.label, state: item.state),
          ),
        ),
      ],
    );
  }
}

class MoveReadinessRow extends StatelessWidget {
  const MoveReadinessRow({
    super.key,
    required this.label,
    required this.state,
  });

  final String label;
  final String state;

  @override
  Widget build(BuildContext context) {
    final color = switch (state) {
      'Complete' => CupertinoColors.systemGreen,
      'Blocked' => CupertinoColors.systemRed,
      _ => CupertinoColors.systemOrange,
    };

    return Row(
      children: [
        Icon(
          switch (state) {
            'Complete' => CupertinoIcons.checkmark_circle_fill,
            'Blocked' => CupertinoIcons.exclamationmark_triangle_fill,
            _ => CupertinoIcons.clock_fill,
          },
          size: 16,
          color: color,
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(label, style: AppTypography.bodySm)),
        Text(
          state,
          style: AppTypography.caption.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class MoveMetaChip extends StatelessWidget {
  const MoveMetaChip({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.muted,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            value,
            style: AppTypography.caption.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _MoveDetailRow extends StatelessWidget {
  const _MoveDetailRow({
    required this.label,
    required this.value,
    this.onTap,
    this.trailing,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final content = Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTypography.caption.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              Text(value, style: AppTypography.body.copyWith(fontWeight: FontWeight.w600)),
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );

    if (onTap == null) return content;

    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: onTap,
      child: content,
    );
  }
}
