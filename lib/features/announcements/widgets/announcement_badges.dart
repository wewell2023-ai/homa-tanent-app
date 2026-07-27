import 'package:flutter/cupertino.dart';

import '../../../design_system/design_system.dart';

class AnnouncementTypeStyle {
  const AnnouncementTypeStyle({
    required this.type,
    required this.label,
    required this.icon,
    required this.accent,
    required this.glassTint,
    required this.glassBorder,
  });

  final String type;
  final String label;
  final IconData icon;
  final Color accent;
  final Color glassTint;
  final Color glassBorder;
}

class AnnouncementPriorityStyle {
  const AnnouncementPriorityStyle({
    required this.accent,
    required this.background,
    required this.border,
    required this.label,
  });

  final Color accent;
  final Color background;
  final Color border;
  final String label;
}

/// Normalizes API values so UI always matches backend enum slugs.
String normalizeAnnouncementType(String? raw) {
  final value = (raw ?? 'notice').trim().toLowerCase().replaceAll(' ', '_');
  switch (value) {
    case 'notice':
    case 'maintenance':
    case 'event':
    case 'package':
    case 'security':
    case 'emergency':
      return value;
    default:
      return 'notice';
  }
}

AnnouncementTypeStyle announcementTypeStyle(String? raw) {
  final type = normalizeAnnouncementType(raw);
  return switch (type) {
    'maintenance' => const AnnouncementTypeStyle(
      type: 'maintenance',
      label: 'Maintenance',
      icon: CupertinoIcons.wrench_fill,
      accent: Color(0xFF7A5AF8),
      glassTint: Color(0xFFF4F3FF),
      glassBorder: Color(0xFFD9D6FE),
    ),
    'event' => const AnnouncementTypeStyle(
      type: 'event',
      label: 'Event',
      icon: CupertinoIcons.calendar,
      accent: Color(0xFF0E9384),
      glassTint: Color(0xFFF0FDF9),
      glassBorder: Color(0xFF99F6E4),
    ),
    'package' => const AnnouncementTypeStyle(
      type: 'package',
      label: 'Package',
      icon: CupertinoIcons.cube_box_fill,
      accent: Color(0xFFCA8504),
      glassTint: Color(0xFFFFFAEB),
      glassBorder: Color(0xFFFEDF89),
    ),
    'security' => const AnnouncementTypeStyle(
      type: 'security',
      label: 'Security',
      icon: CupertinoIcons.lock_shield_fill,
      accent: Color(0xFF444CE7),
      glassTint: Color(0xFFEEF4FF),
      glassBorder: Color(0xFFC7D7FE),
    ),
    'emergency' => const AnnouncementTypeStyle(
      type: 'emergency',
      label: 'Emergency',
      icon: CupertinoIcons.exclamationmark_triangle_fill,
      accent: AppColors.danger,
      glassTint: Color(0xFFFEF3F2),
      glassBorder: Color(0xFFFECDCA),
    ),
    _ => const AnnouncementTypeStyle(
      type: 'notice',
      label: 'Notice',
      icon: CupertinoIcons.speaker_2_fill,
      accent: AppColors.primary,
      glassTint: Color(0xFFF8FAFC),
      glassBorder: Color(0xFFE2E8F0),
    ),
  };
}

AnnouncementPriorityStyle announcementPriorityStyle(String priority) {
  return switch (priority) {
    'emergency' => const AnnouncementPriorityStyle(
      accent: AppColors.danger,
      background: Color(0xFFFEF3F2),
      border: Color(0xFFFECDCA),
      label: 'Emergency',
    ),
    'urgent' => const AnnouncementPriorityStyle(
      accent: AppColors.warning,
      background: Color(0xFFFFFAEB),
      border: Color(0xFFFEDF89),
      label: 'Urgent',
    ),
    'important' => const AnnouncementPriorityStyle(
      accent: AppColors.accent,
      background: Color(0xFFEFF4FF),
      border: Color(0xFFB2CCFF),
      label: 'Important',
    ),
    _ => const AnnouncementPriorityStyle(
      accent: AppColors.textSecondary,
      background: AppColors.surface,
      border: AppColors.border,
      label: 'Normal',
    ),
  };
}

IconData announcementTypeIcon(String? raw) =>
    announcementTypeStyle(raw).icon;

Color announcementTypeIconColor(String? raw) =>
    announcementTypeStyle(raw).accent;

String announcementTypeLabel(String? raw) =>
    announcementTypeStyle(raw).label;

class AnnouncementPriorityBadge extends StatelessWidget {
  const AnnouncementPriorityBadge({super.key, required this.priority});

  final String priority;

  @override
  Widget build(BuildContext context) {
    final style = announcementPriorityStyle(priority);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: style.accent.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: style.accent.withValues(alpha: 0.25)),
      ),
      child: Text(
        style.label,
        style: AppTypography.caption.copyWith(
          color: style.accent,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class AnnouncementTypeBadge extends StatelessWidget {
  const AnnouncementTypeBadge({super.key, required this.type});

  final String type;

  @override
  Widget build(BuildContext context) {
    final style = announcementTypeStyle(type);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: style.accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: style.accent.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, size: 12, color: style.accent),
          const SizedBox(width: 4),
          Text(
            style.label,
            style: AppTypography.caption.copyWith(
              color: style.accent,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class AnnouncementScheduledBadge extends StatelessWidget {
  const AnnouncementScheduledBadge({super.key, required this.startsAt});

  final String startsAt;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.2)),
      ),
      child: Text(
        'Scheduled · ${formatAnnouncementTime(startsAt)}',
        style: AppTypography.caption.copyWith(
          color: AppColors.warning,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

String formatAnnouncementTime(String? iso) {
  if (iso == null || iso.isEmpty) return '';
  final parsed = DateTime.tryParse(iso);
  if (parsed == null) return '';
  final local = parsed.toLocal();
  final month = _monthName(local.month);
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  final period = local.hour >= 12 ? 'PM' : 'AM';
  return '$month ${local.day}, ${local.year} · $hour:$minute $period';
}

String _monthName(int month) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return months[month - 1];
}
