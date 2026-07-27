import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/notification_badge_icon.dart';
import '../utils/home_greeting.dart';

class HomeDashboardHeader extends StatelessWidget {
  const HomeDashboardHeader({
    super.key,
    required this.userName,
    required this.buildingName,
    this.unitLine,
    required this.unreadCount,
    this.onRefresh,
  });

  final String userName;
  final String buildingName;
  final String? unitLine;
  final int unreadCount;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final greeting = greetingForTime(DateTime.now());
    final firstName = firstNameFrom(userName);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$greeting, $firstName',
                style: AppTypography.body.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                buildingName,
                style: AppTypography.headline.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (unitLine != null && unitLine!.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    const Icon(
                      CupertinoIcons.location_solid,
                      size: 14,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        unitLine!,
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (onRefresh != null)
          CupertinoButton(
            padding: EdgeInsets.zero,
            minimumSize: const Size(32, 32),
            onPressed: onRefresh,
            child: const Icon(
              CupertinoIcons.arrow_clockwise,
              color: AppColors.textSecondary,
              size: 20,
            ),
          ),
        CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: const Size(34, 34),
          onPressed: () => context.push(RoutePaths.profile),
          child: const Icon(
            CupertinoIcons.person_circle,
            size: 22,
            color: AppColors.textPrimary,
          ),
        ),
        CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: const Size(34, 34),
          onPressed: () => context.push(RoutePaths.notifications),
          child: NotificationBadgeIcon(
            icon: CupertinoIcons.bell,
            badgeCount: unreadCount,
            size: 20,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
