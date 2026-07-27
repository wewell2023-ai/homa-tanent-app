import '../models/resident_dashboard.dart';

const int maxFeaturedAnnouncements = 3;

/// Up to three announcements for the home carousel — pinned first, then by schedule.
List<DashboardPreviewRow> featuredAnnouncementRows(
  List<DashboardPreviewRow> preview,
) {
  if (preview.isEmpty) return const [];

  final sorted = [...preview]
      .where((row) => !_isUnitTargetedRow(row))
      .toList()
    ..sort((a, b) {
      if (a.pinned != b.pinned) {
        return a.pinned ? -1 : 1;
      }

      final aStart = _parseDate(a.startsAt ?? a.occurredAt ?? '');
      final bStart = _parseDate(b.startsAt ?? b.occurredAt ?? '');
      if (aStart != null && bStart != null) {
        return aStart.compareTo(bStart);
      }
      if (aStart != null) return -1;
      if (bStart != null) return 1;

      return 0;
    });

  return sorted.take(maxFeaturedAnnouncements).toList();
}

DateTime? _parseDate(String iso) {
  return DateTime.tryParse(iso)?.toLocal();
}

bool _isUnitTargetedRow(DashboardPreviewRow row) {
  final source = row.source?.trim().toLowerCase();
  if (source == null || source.isEmpty) return false;

  return source == 'unit' ||
      source.contains('unit') ||
      source.contains('single_unit') ||
      source.contains('my_unit');
}
