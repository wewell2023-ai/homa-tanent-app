import 'package:flutter/cupertino.dart';

import '../../../design_system/design_system.dart';
import '../models/staff_task.dart';
import '../models/staff_task_meta.dart';
import '../../work_orders/widgets/staff_work_order_parts_section.dart';
import 'staff_notes_section.dart';
import 'staff_photos_section.dart';

class StaffTaskDetailBody extends StatelessWidget {
  const StaffTaskDetailBody({super.key, required this.task});

  final StaffTask task;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Text(task.title, style: AppTypography.title),
        const SizedBox(height: AppSpacing.md),
        _Row(label: 'Type', value: task.kind.label),
        if (task.status != null) _Row(label: 'Status', value: task.status!),
        if (task.priority != null) _Row(label: 'Priority', value: task.priority!),
        if (task.buildingName != null) _Row(label: 'Building', value: task.buildingName!),
        if (task.unitNumber != null) _Row(label: 'Unit', value: task.unitNumber!),
        if (task.residentName != null) _Row(label: 'Resident', value: task.residentName!),
        if (task.dueAt != null) _Row(label: 'Due', value: task.dueAt!),
        if (task.description != null) ...[
          const SizedBox(height: AppSpacing.lg),
          Text('Description', style: AppTypography.label),
          const SizedBox(height: AppSpacing.xs),
          Text(task.description!, style: AppTypography.body),
        ],
        if (task.attachments.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          Text('Attachments', style: AppTypography.label),
          const SizedBox(height: AppSpacing.sm),
          ...task.attachments.map(
            (a) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Text(a.label, style: AppTypography.body),
            ),
          ),
        ],
        if (task.history.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          Text('History', style: AppTypography.label),
          const SizedBox(height: AppSpacing.sm),
          ...task.history.map(_HistoryTile.new),
        ],
        const SizedBox(height: AppSpacing.lg),
        if (task.kind == StaffTaskKind.workOrder) ...[
          StaffWorkOrderPartsSection(workOrderId: task.id),
          const SizedBox(height: AppSpacing.lg),
        ],
        StaffPhotosSection(kind: task.kind, taskId: task.id),
        const SizedBox(height: AppSpacing.lg),
        StaffNotesSection(kind: task.kind, taskId: task.id),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
            ),
          ),
          Expanded(child: Text(value, style: AppTypography.body)),
        ],
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile(this.entry);

  final StaffTaskHistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    final detail = [
      if (entry.oldValue != null && entry.newValue != null)
        '${entry.oldValue} → ${entry.newValue}',
      if (entry.performerName != null) entry.performerName,
    ].whereType<String>().join(' · ');

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(entry.action.replaceAll('_', ' '), style: AppTypography.label),
          if (detail.isNotEmpty)
            Text(
              detail,
              style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
            ),
        ],
      ),
    );
  }
}
