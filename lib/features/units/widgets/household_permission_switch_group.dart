import 'package:flutter/cupertino.dart';

import '../../../core/theme.dart';
import '../../../design_system/design_system.dart';
import '../models/household_permission_model.dart';

class HouseholdPermissionSwitchGroup extends StatelessWidget {
  const HouseholdPermissionSwitchGroup({
    super.key,
    required this.group,
    required this.values,
    required this.onChanged,
    this.enabled = false,
    this.readOnlyMessage,
  });

  final HouseholdPermissionCatalogGroup group;
  final Map<String, bool> values;
  final void Function(String permission, bool value) onChanged;
  final bool enabled;
  final String? readOnlyMessage;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            group.title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          if (group.subtitle != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              group.subtitle!,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ],
          if (group.entries.isEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              readOnlyMessage ?? 'No switches are exposed for this group yet.',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ] else ...[
            const SizedBox(height: AppSpacing.sm),
            for (final entry in group.entries) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      entry.label,
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                  CupertinoSwitch(
                    value: values[entry.key] ?? false,
                    onChanged: enabled
                        ? (value) => onChanged(entry.key, value)
                        : null,
                  ),
                ],
              ),
              if (entry != group.entries.last)
                const SizedBox(height: AppSpacing.sm),
            ],
          ],
        ],
      ),
    );
  }
}
