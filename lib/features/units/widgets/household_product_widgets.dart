import 'package:flutter/cupertino.dart';

import '../../../core/theme.dart';
import '../../../design_system/design_system.dart';
import '../services/household_service.dart';
import '../utils/household_ui_context.dart';
import 'occupancy_lifecycle_badge.dart';

class HouseholdSectionHeader extends StatelessWidget {
  const HouseholdSectionHeader({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTypography.sectionTitle),
          if (subtitle != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              subtitle!,
              style: AppTypography.secondary.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Family-style household roster — people first, not admin sections.
class HouseholdFamilyRoster extends StatelessWidget {
  const HouseholdFamilyRoster({
    super.key,
    required this.ui,
    this.onMemberTap,
    this.onAssignManager,
    this.assigningUserId,
    this.onRemoveMember,
    this.canRemoveMembers = false,
  });

  final HouseholdUiContext ui;
  final void Function(HouseholdMember member)? onMemberTap;
  final void Function(HouseholdMember member)? onAssignManager;
  final String? assigningUserId;
  final void Function(HouseholdMember member)? onRemoveMember;
  final bool canRemoveMembers;

  @override
  Widget build(BuildContext context) {
    final owner = ui.currentPropertyOwner;
    final manager = ui.currentHouseholdManager;
    final members = ui.householdMembers;
    final ownerId = owner?.id;
    final managerId = manager?.id;

    final people = <_PersonEntry>[];

    if (owner != null && !owner.isEmpty) {
      people.add(
        _PersonEntry(
          name: owner.name,
          roleLabel: 'Property Owner',
          personId: owner.id,
        ),
      );
    }

    if (manager != null && !manager.isEmpty && manager.id != ownerId) {
      people.add(
        _PersonEntry(
          name: manager.name,
          roleLabel: 'Household Manager',
          personId: manager.id,
          highlighted: true,
        ),
      );
    } else if (!ui.hasAssignedManager && ui.isPropertyOwner) {
      people.add(
        const _PersonEntry(
          name: 'Not assigned yet',
          roleLabel: 'Household Manager',
          isPlaceholder: true,
        ),
      );
    }

    for (final member in members) {
      if (member.userId == ownerId || member.userId == managerId) continue;
      people.add(
        _PersonEntry(
          name: member.userName ?? member.userEmail ?? 'Member',
          roleLabel: 'Household Member',
          member: member,
          statusLabel: member.lifecycleStatus == null
              ? null
              : member.lifecycleLabel,
          statusDetails: member.lifecycleDetails == null
              ? const []
              : [member.lifecycleDetails!],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: CupertinoColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: CupertinoColors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  CupertinoIcons.house_fill,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              const Text(
                'Household',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          if (people.isEmpty)
            const Text(
              'No one listed yet.',
              style: TextStyle(color: AppColors.textSecondary),
            )
          else
            ...people.map(
              (person) => HouseholdPersonRow(
                name: person.name,
                roleLabel: person.roleLabel,
                highlighted: person.highlighted,
                isPlaceholder: person.isPlaceholder,
                statusLabel: person.statusLabel,
                statusDetails: person.statusDetails,
                trailing: _trailingFor(person),
                onTap: person.member != null && onMemberTap != null
                    ? () => onMemberTap!(person.member!)
                    : null,
              ),
            ),
        ],
      ),
    );
  }

  Widget? _trailingFor(_PersonEntry person) {
    final member = person.member;
    if (member == null || person.isPlaceholder) return null;

    if (ui.canAssignManager &&
        onAssignManager != null &&
        !member.isHouseholdManager &&
        member.userId != ui.currentPropertyOwner?.id) {
      final busy = assigningUserId == member.userId;
      return CupertinoButton(
        padding: EdgeInsets.zero,
        onPressed: busy ? null : () => onAssignManager!(member),
        child: busy
            ? const CupertinoActivityIndicator()
            : Text(
                ui.hasAssignedManager ? 'Change manager' : 'Set as manager',
                style: const TextStyle(fontSize: 14),
              ),
      );
    }

    if (canRemoveMembers &&
        onRemoveMember != null &&
        !member.isHouseholdManager &&
        member.userId != ui.currentPropertyOwner?.id) {
      return CupertinoButton(
        padding: EdgeInsets.zero,
        onPressed: () => onRemoveMember!(member),
        child: const Text(
          'Remove',
          style: TextStyle(color: CupertinoColors.systemRed, fontSize: 14),
        ),
      );
    }

    return null;
  }
}

class _PersonEntry {
  const _PersonEntry({
    required this.name,
    required this.roleLabel,
    this.member,
    this.personId,
    this.highlighted = false,
    this.isPlaceholder = false,
    this.statusLabel,
    this.statusDetails = const [],
  });

  final String name;
  final String roleLabel;
  final HouseholdMember? member;
  final String? personId;
  final bool highlighted;
  final bool isPlaceholder;
  final String? statusLabel;
  final List<String> statusDetails;
}

class HouseholdPersonRow extends StatelessWidget {
  const HouseholdPersonRow({
    super.key,
    required this.name,
    required this.roleLabel,
    this.highlighted = false,
    this.isPlaceholder = false,
    this.statusLabel,
    this.statusDetails = const [],
    this.trailing,
    this.onTap,
  });

  final String name;
  final String roleLabel;
  final bool highlighted;
  final bool isPlaceholder;
  final String? statusLabel;
  final List<String> statusDetails;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
    final row = Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: highlighted
                  ? AppColors.primary.withValues(alpha: 0.12)
                  : AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(
                color: highlighted
                    ? AppColors.primary.withValues(alpha: 0.3)
                    : AppColors.border,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              initial,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: isPlaceholder
                    ? AppColors.textSecondary
                    : AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (statusLabel != null || statusDetails.isNotEmpty) ...[
                  Row(
                    children: [
                      if (statusLabel != null)
                        OccupancyLifecycleBadge(
                          lifecycleStatus: _badgeLifecycleFor(statusLabel!),
                          isOperational: null,
                        ),
                      if (statusLabel != null && statusDetails.isNotEmpty)
                        const SizedBox(width: AppSpacing.xs),
                      if (statusDetails.isNotEmpty)
                        Flexible(
                          child: Text(
                            statusDetails.join(' • '),
                            style: AppTypography.caption.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                ],
                Text(
                  name,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                    color: isPlaceholder
                        ? AppColors.textSecondary
                        : AppColors.textPrimary,
                  ),
                ),
                Text(
                  roleLabel,
                  style: AppTypography.caption.copyWith(
                    color: highlighted
                        ? AppColors.primary
                        : AppColors.textSecondary,
                    fontWeight: highlighted ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) ...<Widget>[trailing!],
        ],
      ),
    );

    if (onTap == null) return row;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: row,
    );
  }
}

String? _badgeLifecycleFor(String label) {
  return switch (label.toLowerCase()) {
    'pending' => 'pending',
    'active' => 'active',
    'moving out' => 'moving_out',
    'expired' => 'expired',
    'ended' => 'ended',
    _ => null,
  };
}

class HouseholdSummaryCard extends StatelessWidget {
  const HouseholdSummaryCard({
    super.key,
    required this.memberCount,
    this.managerFirstName,
    this.onTap,
  });

  final int memberCount;
  final String? managerFirstName;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final totalPeople = memberCount;
    final countLabel = totalPeople == 1 ? '1 member' : '$totalPeople members';
    final managerLine = managerFirstName != null
        ? '$managerFirstName manages invitations'
        : 'Manage people in your home';

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: CupertinoColors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: CupertinoColors.black.withValues(alpha: 0.04),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Household',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              countLabel,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              managerLine,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(height: AppSpacing.md),
              Row(
                children: const [
                  Text(
                    'View household',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  SizedBox(width: 4),
                  Icon(
                    CupertinoIcons.arrow_right,
                    size: 16,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class HouseholdPreviewFactCard extends StatelessWidget {
  const HouseholdPreviewFactCard({
    super.key,
    required this.label,
    required this.value,
    this.icon,
  });

  final String label;
  final String value;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, color: AppColors.primary, size: 20),
            const SizedBox(width: AppSpacing.sm),
          ],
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
                const SizedBox(height: AppSpacing.xs),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
