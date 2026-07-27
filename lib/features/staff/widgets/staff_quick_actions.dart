import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../../assets/utils/asset_qr_parser.dart';
import '../../onboarding/screens/qr_scan_screen.dart';
import '../analytics/staff_analytics.dart';
class StaffQuickActions extends StatelessWidget {
  const StaffQuickActions({super.key, required this.onStartShift});

  final VoidCallback onStartShift;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Quick actions', style: AppTypography.title),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            _Chip(
              label: 'Start shift',
              icon: CupertinoIcons.play_fill,
              onTap: () {
                StaffAnalytics.quickActionUsed('start_shift');
                onStartShift();
              },
            ),
            _Chip(
              label: "Today's tasks",
              icon: CupertinoIcons.sun_max_fill,
              onTap: () {
                StaffAnalytics.quickActionUsed('open_my_day');
                context.push(RoutePaths.staffMyDay);
              },
            ),
            _Chip(
              label: 'Overdue',
              icon: CupertinoIcons.exclamationmark_triangle_fill,
              onTap: () {
                StaffAnalytics.quickActionUsed('open_overdue');
                context.push('${RoutePaths.staffMyDay}?section=overdue');
              },
            ),
            _Chip(
              label: 'Building OS',
              icon: CupertinoIcons.sparkles,
              onTap: () {
                StaffAnalytics.quickActionUsed('open_building_os');
                context.go(RoutePaths.staffBuildingOs);
              },
            ),
            _Chip(
              label: 'Messages',
              icon: CupertinoIcons.chat_bubble_2_fill,
              onTap: () {
                StaffAnalytics.quickActionUsed('open_messages');
                context.go(RoutePaths.staffMessages);
              },
            ),
            _Chip(
              label: 'Scan asset',
              icon: CupertinoIcons.qrcode_viewfinder,
              onTap: () async {
                StaffAnalytics.quickActionUsed('scan_asset');
                final raw = await Navigator.of(context).push<String>(
                  CupertinoPageRoute(builder: (_) => const QrScanScreen()),
                );
                final token = parseAssetQrToken(raw ?? '');
                if (token == null || !context.mounted) return;
                context.push(
                  '${RoutePaths.staffAssetLookup}?token=${Uri.encodeComponent(token)}',
                );
              },
            ),
          ],
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      onPressed: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.primary),
          const SizedBox(width: AppSpacing.xs),
          Text(label, style: AppTypography.caption),
        ],
      ),
    );
  }
}
