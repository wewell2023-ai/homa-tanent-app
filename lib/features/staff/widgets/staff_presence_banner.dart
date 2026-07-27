import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design_system/design_system.dart';
import '../providers/staff_presence_provider.dart';

class StaffPresenceBanner extends ConsumerWidget {
  const StaffPresenceBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final presence = ref.watch(staffPresenceProvider);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                presence.isOnShift
                    ? CupertinoIcons.dot_radiowaves_left_right
                    : CupertinoIcons.moon,
                size: 16,
                color: presence.isOnShift ? AppColors.success : AppColors.textSecondary,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                presence.isOnShift ? 'On shift' : 'Off duty',
                style: AppTypography.label,
              ),
            ],
          ),
          if (presence.assignedBuildingName != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Building: ${presence.assignedBuildingName}',
              style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
            ),
          ],
          if (presence.lastActiveAt != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Last active: ${_format(presence.lastActiveAt!)}',
              style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ],
      ),
    );
  }

  String _format(DateTime dt) {
    final local = dt.toLocal();
    return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }
}
