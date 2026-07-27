import 'package:flutter/cupertino.dart';

import '../../../design_system/design_system.dart';

class NotificationTypeIcon extends StatelessWidget {
  const NotificationTypeIcon({super.key, required this.type});

  final String type;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = _style(type);

    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Icon(icon, size: 18, color: color),
    );
  }

  (IconData, Color) _style(String type) {
    if (type.contains('maintenance')) {
      return (CupertinoIcons.wrench_fill, AppColors.primary);
    }
    if (type.contains('reservation')) {
      return (CupertinoIcons.calendar, AppColors.accent);
    }
    if (type.contains('announcement')) {
      return (CupertinoIcons.speaker_2_fill, AppColors.warning);
    }
    if (type.contains('household') || type.contains('invite') || type.contains('occupancy')) {
      return (CupertinoIcons.person_2_fill, AppColors.success);
    }
    if (type.contains('visitor') || type.contains('pass')) {
      return (CupertinoIcons.car_detailed, AppColors.primary);
    }
    if (type.contains('revoked') || type.contains('rejected') || type.contains('urgent')) {
      return (CupertinoIcons.exclamationmark_shield_fill, AppColors.danger);
    }
    return (CupertinoIcons.bell_fill, AppColors.textSecondary);
  }
}
