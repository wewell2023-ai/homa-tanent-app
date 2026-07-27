import 'package:flutter/cupertino.dart';

import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../models/resident_dashboard.dart';
import 'home_section_header.dart';

abstract final class _MaintenanceCalendarPalette {
  static const background = CupertinoColors.white;
  static const border = Color(0xFFE8ECF2);
}

class _MaintenanceItemStyle {
  const _MaintenanceItemStyle({required this.accent, required this.icon});

  final Color accent;
  final IconData icon;
}

_MaintenanceItemStyle _maintenanceItemStyle(DashboardPreviewRow row) {
  if (row.source == 'maintenance_plan') {
    return const _MaintenanceItemStyle(
      accent: Color(0xFF2E6BFF),
      icon: CupertinoIcons.calendar_badge_plus,
    );
  }

  return const _MaintenanceItemStyle(
    accent: Color(0xFFFF453A),
    icon: CupertinoIcons.wrench_fill,
  );
}

class HomeUpcomingMaintenanceCard extends StatelessWidget {
  const HomeUpcomingMaintenanceCard({
    super.key,
    required this.preview,
    required this.onOpen,
  });

  final List<DashboardPreviewRow> preview;
  final void Function(String deepLink) onOpen;

  @override
  Widget build(BuildContext context) {
    if (preview.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomeSectionHeader(
          title: 'Maintenance calendar',
          icon: CupertinoIcons.calendar,
          onViewAll: () => onOpen(RoutePaths.announcementsList),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          decoration: BoxDecoration(
            color: _MaintenanceCalendarPalette.background,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: _MaintenanceCalendarPalette.border),
            // Removed shadow for flat card
            boxShadow: null,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var index = 0; index < preview.length; index++) ...[
                _MaintenanceCalendarRow(
                  row: preview[index],
                  style: _maintenanceItemStyle(preview[index]),
                  onTap: preview[index].deepLink.isEmpty
                      ? null
                      : () => onOpen(preview[index].deepLink),
                ),
                if (index < preview.length - 1)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.sm,
                    ),
                    child: Container(
                      height: 1,
                      color: _MaintenanceCalendarPalette.border,
                    ),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _MaintenanceCalendarRow extends StatelessWidget {
  const _MaintenanceCalendarRow({
    required this.row,
    required this.style,
    this.onTap,
  });

  final DashboardPreviewRow row;
  final _MaintenanceItemStyle style;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: Size.zero,
      onPressed: onTap,
      child: Align(
        alignment: Alignment.centerLeft,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: style.accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(color: style.accent.withValues(alpha: 0.25)),
              ),
              child: Icon(style.icon, size: 16, color: style.accent),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.body.copyWith(
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF111318),
                      height: 1.25,
                    ),
                  ),
                  if (row.subtitle != null && row.subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      row.subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        color: const Color(0xFF5D6573),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (row.source == 'maintenance_plan') ...[
              const SizedBox(width: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: style.accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(
                    color: style.accent.withValues(alpha: 0.25),
                  ),
                ),
                child: Text(
                  'PM',
                  style: AppTypography.caption.copyWith(
                    color: style.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
