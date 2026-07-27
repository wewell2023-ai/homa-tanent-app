import 'package:flutter/cupertino.dart';

import '../../../core/theme.dart';

String occupancyLifecycleLabel(String? lifecycleStatus) {
  return switch (lifecycleStatus) {
    'pending' => 'Pending',
    'active' => 'Active',
    'moving_out' => 'Moving out',
    'expired' => 'Expired',
    'ended' => 'Ended',
    null => 'Unknown',
    _ => lifecycleStatus.replaceAll('_', ' '),
  };
}

String occupancyLifecycleHeadline({
  required String? lifecycleStatus,
  required bool? isOperational,
  String? startDate,
}) {
  final lifecycle = lifecycleStatus?.trim();
  if (lifecycle == 'pending') {
    return startDate == null || startDate.isEmpty
        ? 'Access starts soon'
        : 'Access starts on $startDate';
  }
  if (lifecycle == 'active') {
    return 'Active resident';
  }
  if (lifecycle == 'moving_out') {
    return 'Moving out';
  }
  if (lifecycle == 'expired') {
    return 'Expired';
  }
  if (lifecycle == 'ended') {
    return 'Ended';
  }
  if (isOperational == true) {
    return 'Active resident';
  }
  return 'Occupancy status unavailable';
}

Color occupancyLifecycleColor(String? lifecycleStatus, {bool? isOperational}) {
  return switch (lifecycleStatus) {
    'pending' => CupertinoColors.systemOrange,
    'active' => CupertinoColors.activeGreen,
    'moving_out' => CupertinoColors.systemBlue,
    'expired' => CupertinoColors.systemRed,
    'ended' => AppColors.textSecondary,
    _ =>
      isOperational == true
          ? CupertinoColors.activeGreen
          : AppColors.textSecondary,
  };
}

class OccupancyLifecycleBadge extends StatelessWidget {
  const OccupancyLifecycleBadge({
    super.key,
    required this.lifecycleStatus,
    this.isOperational,
  });

  final String? lifecycleStatus;
  final bool? isOperational;

  @override
  Widget build(BuildContext context) {
    final label = occupancyLifecycleLabel(lifecycleStatus);
    final color = occupancyLifecycleColor(
      lifecycleStatus,
      isOperational: isOperational,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
