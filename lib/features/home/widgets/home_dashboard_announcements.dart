import 'package:flutter/cupertino.dart';

import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../models/resident_dashboard.dart';
import '../utils/home_announcement_selection.dart';
import 'home_section_header.dart';
import '../../announcements/widgets/announcement_badges.dart';

class HomeBuildingAnnouncements extends StatefulWidget {
  const HomeBuildingAnnouncements({
    super.key,
    required this.preview,
    required this.onOpen,
  });

  final List<DashboardPreviewRow> preview;
  final void Function(String deepLink) onOpen;

  @override
  State<HomeBuildingAnnouncements> createState() =>
      _HomeBuildingAnnouncementsState();
}

class _HomeBuildingAnnouncementsState extends State<HomeBuildingAnnouncements> {
  late final PageController _pageController;
  int _page = 0;

  bool get _hasMultipleCards =>
      featuredAnnouncementRows(widget.preview).length > 1;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(
      viewportFraction: _hasMultipleCards ? 0.86 : 1.0,
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final featured = featuredAnnouncementRows(widget.preview);
    if (featured.isEmpty) return const SizedBox.shrink();

    const sectionTitle = 'Announcements';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomeSectionHeader(
          title: sectionTitle,
          icon: CupertinoIcons.speaker_2_fill,
          onViewAll: () => widget.onOpen(RoutePaths.announcementsList),
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          height: 160,
          child: PageView.builder(
            controller: _pageController,
            itemCount: featured.length,
            onPageChanged: (index) => setState(() => _page = index),
            itemBuilder: (context, index) {
              return Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: _hasMultipleCards ? AppSpacing.xs : 0,
                ),
                child: _AnnouncementPriorityCard(
                  row: featured[index],
                  onTap: featured[index].deepLink.isEmpty
                      ? null
                      : () => widget.onOpen(featured[index].deepLink),
                ),
              );
            },
          ),
        ),
        if (featured.length > 1) ...[
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < featured.length; i++) ...[
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: i == _page ? 16 : 7,
                  height: 6,
                  decoration: BoxDecoration(
                    color: i == _page
                        ? AppColors.accent
                        : AppColors.accent.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                if (i < featured.length - 1) const SizedBox(width: 6),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _AnnouncementPriorityCard extends StatelessWidget {
  const _AnnouncementPriorityCard({required this.row, this.onTap});

  final DashboardPreviewRow row;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final type = _announcementCardTypeStyle(row.type);
    final priority = (row.status ?? '').trim().toLowerCase();

    return GestureDetector(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 136),
        decoration: BoxDecoration(
          color: CupertinoColors.white,
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: type.accent.withValues(alpha: 0.5)),
          // Shadow removed for flat card appearance
          boxShadow: null,
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _TypePill(
                  label: type.label.toUpperCase(),
                  icon: type.icon,
                  color: type.accent,
                ),
                if (priority.isNotEmpty && priority != 'normal') ...[
                  const SizedBox(width: 8),
                  _PriorityPill(priority: priority),
                ],
              ],
            ),
            const SizedBox(height: 14),
            Text(
              row.title,
              style: AppTypography.title.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                fontSize: 17,
                height: 1.2,
                letterSpacing: -0.2,
              ),
            ),
            if ((row.subtitle ?? '').trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                _announcementPreviewText(row.subtitle!),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.25,
                ),
              ),
            ],
            const Spacer(),
            Row(
              children: [
                Container(
                  width: 28,
                  height: 3,
                  decoration: BoxDecoration(
                    color: type.accent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(width: 10),
                if (_announcementCountdown(row) == 'Happening now') ...[
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Color(0xFFEF4444),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Text(
                    _announcementCountdown(row),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
  );
}

String _announcementPreviewText(String text) {
  final normalized = text.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (normalized.length <= 84) return normalized;
  return '${normalized.substring(0, 84).trimRight()}…';
}
}

AnnouncementTypeStyle _announcementCardTypeStyle(String? raw) {
  final type = normalizeAnnouncementType(raw);
  return switch (type) {
    'maintenance' => const AnnouncementTypeStyle(
      type: 'maintenance',
      label: 'Maintenance',
      icon: CupertinoIcons.wrench_fill,
      accent: Color(0xFFF59E0B),
      glassTint: Color(0xFFFFF7ED),
      glassBorder: Color(0xFFFDE68A),
    ),
    'event' => const AnnouncementTypeStyle(
      type: 'event',
      label: 'Event',
      icon: CupertinoIcons.calendar,
      accent: Color(0xFF10B981),
      glassTint: Color(0xFFE8F8EE),
      glassBorder: Color(0xFFA7F3D0),
    ),
    'security' => const AnnouncementTypeStyle(
      type: 'security',
      label: 'Security',
      icon: CupertinoIcons.lock_shield_fill,
      accent: Color(0xFF8B5CF6),
      glassTint: Color(0xFFF0E8FF),
      glassBorder: Color(0xFFD8B4FE),
    ),
    'emergency' => const AnnouncementTypeStyle(
      type: 'emergency',
      label: 'Emergency',
      icon: CupertinoIcons.exclamationmark_triangle_fill,
      accent: Color(0xFFEF4444),
      glassTint: Color(0xFFFFE8E8),
      glassBorder: Color(0xFFFCA5A5),
    ),
    _ => const AnnouncementTypeStyle(
      type: 'notice',
      label: 'Notice',
      icon: CupertinoIcons.speaker_2_fill,
      accent: Color(0xFF2E6BFF),
      glassTint: Color(0xFFEAF2FF),
      glassBorder: Color(0xFFBFD4FF),
    ),
  };
}

class _TypePill extends StatelessWidget {
  const _TypePill({
    required this.label,
    required this.icon,
    required this.color,
  });

  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTypography.caption.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}

String _announcementCountdown(DashboardPreviewRow row) {
  if (row.startsAt == null || row.startsAt!.isEmpty) {
    return 'Recently posted';
  }

  final date = DateTime.tryParse(row.startsAt!);
  if (date == null) {
    return 'Recently posted';
  }

  final now = DateTime.now();
  final diff = date.difference(now);

  if (diff.inHours.abs() < 1) {
    return 'Happening now';
  }

  if (diff.inDays > 1) {
    return '${diff.inDays} days remaining';
  }

  if (diff.inDays == 1) {
    return '1 day remaining';
  }

  return 'Today';
}

class _PriorityPill extends StatelessWidget {
  const _PriorityPill({required this.priority});

  final String priority;

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;

    switch (priority) {
      case 'emergency':
        bg = const Color(0xFFFFE8E8);
        fg = const Color(0xFFEF4444);
        break;
      case 'urgent':
        bg = const Color(0xFFFFF4E5);
        fg = const Color(0xFFF59E0B);
        break;
      default:
        bg = const Color(0xFFEAF2FF);
        fg = const Color(0xFF2E6BFF);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        priority.toUpperCase(),
        style: AppTypography.caption.copyWith(
          color: fg,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
