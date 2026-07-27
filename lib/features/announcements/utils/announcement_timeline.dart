import '../services/announcements_service.dart';
import '../widgets/announcement_badges.dart';

class AnnouncementTimelineMilestone {
  const AnnouncementTimelineMilestone({
    required this.label,
    required this.position,
  });

  final String label;

  /// 0.0 – 1.0 along the track (scheduled → done).
  final double position;
}

class AnnouncementTimelineProgress {
  const AnnouncementTimelineProgress({
    required this.value,
    required this.startLabel,
    required this.endLabel,
    required this.phase,
    required this.milestones,
    this.statusLabel,
  });

  /// 0.0 at [starts_at], 1.0 at [expires_at].
  final double value;
  final String startLabel;
  final String endLabel;
  final String? statusLabel;
  final AnnouncementTimelinePhase phase;
  final List<AnnouncementTimelineMilestone> milestones;
}

enum AnnouncementTimelinePhase {
  upcoming,
  active,
  ended,
}

/// Progress from announcement start through end (requires both timestamps).
AnnouncementTimelineProgress? announcementTimelineProgress(
  BuildingAnnouncement announcement, {
  DateTime? now,
}) {
  final clock = now ?? DateTime.now();
  final start = _parse(announcement.startsAt);
  final end = _parse(announcement.expiresAt);

  if (start == null || end == null || !end.isAfter(start)) {
    return null;
  }

  final startLabel = formatAnnouncementTime(announcement.startsAt);
  final endLabel = formatAnnouncementTime(announcement.expiresAt);
  final milestones = _buildMilestones();

  if (clock.isBefore(start)) {
    return AnnouncementTimelineProgress(
      value: 0,
      startLabel: startLabel,
      endLabel: endLabel,
      statusLabel: 'Starts in ${_formatDuration(start.difference(clock))}',
      phase: AnnouncementTimelinePhase.upcoming,
      milestones: milestones,
    );
  }

  if (!clock.isBefore(end)) {
    return AnnouncementTimelineProgress(
      value: 1,
      startLabel: startLabel,
      endLabel: endLabel,
      statusLabel: 'Ended',
      phase: AnnouncementTimelinePhase.ended,
      milestones: milestones,
    );
  }

  final totalMs = end.difference(start).inMilliseconds;
  final elapsedMs = clock.difference(start).inMilliseconds;

  return AnnouncementTimelineProgress(
    value: (elapsedMs / totalMs).clamp(0.0, 1.0),
    startLabel: startLabel,
    endLabel: endLabel,
    statusLabel: '${_formatDuration(end.difference(clock))} left',
    phase: AnnouncementTimelinePhase.active,
    milestones: milestones,
  );
}

/// Milestones use the same scale as progress fill: [starts_at] → [expires_at].
List<AnnouncementTimelineMilestone> _buildMilestones() {
  return const [
    AnnouncementTimelineMilestone(label: 'Scheduled', position: 0),
    AnnouncementTimelineMilestone(label: 'Started', position: 0),
    AnnouncementTimelineMilestone(label: 'Done', position: 1),
  ];
}

DateTime? _parse(String? iso) {
  if (iso == null || iso.isEmpty) return null;
  return DateTime.tryParse(iso)?.toLocal();
}

String _formatDuration(Duration duration) {
  if (duration.isNegative) return 'now';
  if (duration.inDays >= 1) {
    final days = duration.inDays;
    return '$days day${days == 1 ? '' : 's'}';
  }
  if (duration.inHours >= 1) {
    final hours = duration.inHours;
    return '$hours hr${hours == 1 ? '' : 's'}';
  }
  if (duration.inMinutes >= 1) {
    final minutes = duration.inMinutes;
    return '$minutes min';
  }
  return 'soon';
}
