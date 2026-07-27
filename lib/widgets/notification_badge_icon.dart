import 'package:flutter/cupertino.dart';

import '../design_system/design_system.dart';

/// Bell (or tab) icon with a small unread count badge.
class NotificationBadgeIcon extends StatelessWidget {
  const NotificationBadgeIcon({
    super.key,
    required this.icon,
    this.badgeCount = 0,
    this.size = 22,
    this.color,
  });

  final IconData icon;
  final int badgeCount;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final displayCount = badgeCount > 99 ? '99+' : '$badgeCount';
    final badgeSize = (size * 0.72).clamp(14.0, 22.0);
    final badgeFontSize = (badgeSize * 0.48).clamp(9.0, 12.0);
    final badgeHorizontalPadding = (badgeSize * 0.2).clamp(3.0, 5.0);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Icon(icon, size: size, color: color),
          if (badgeCount > 0)
            Positioned(
              right: -(badgeSize * 0.45),
              top: -(badgeSize * 0.35),
              child: Container(
                constraints: BoxConstraints(
                  minWidth: badgeSize,
                  minHeight: badgeSize,
                ),
                padding: EdgeInsets.symmetric(
                  horizontal: badgeHorizontalPadding,
                ),
                decoration: BoxDecoration(
                  color: AppColors.danger,
                  borderRadius: BorderRadius.circular(badgeSize / 2),
                  border: Border.all(color: AppColors.surface, width: 1),
                ),
                alignment: Alignment.center,
                child: Text(
                  displayCount,
                  style: AppTypography.caption.copyWith(
                    color: CupertinoColors.white,
                    fontSize: badgeFontSize,
                    fontWeight: FontWeight.w700,
                    height: 1,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
