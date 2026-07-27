import 'package:flutter/cupertino.dart';

import '../design_system/design_system.dart';
import '../models/timeline_item.dart';
import 'error_state.dart';
import 'operational_empty_states.dart';
import 'skeleton_loader.dart';

export 'operational_empty_states.dart' show OperationalEmptyStates;

class OperationalTimeline extends StatelessWidget {
  const OperationalTimeline({
    super.key,
    required this.items,
    this.isLoading = false,
    this.error,
    this.onRetry,
    this.title = 'Activity history',
  });

  final List<TimelineItem> items;
  final bool isLoading;
  final String? error;
  final VoidCallback? onRetry;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTypography.sectionTitle.copyWith(
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Who did what and when',
          style: AppTypography.secondary.copyWith(color: AppColors.secondary),
        ),
        const SizedBox(height: AppSpacing.md),
        if (isLoading)
          const SkeletonTimeline(rows: 3)
        else if (error != null)
          ErrorState(message: error!, onRetry: onRetry)
        else if (items.isEmpty)
          OperationalEmptyStates.timeline()
        else
          ..._groupedEntries(items).map(
            (entry) => _TimelineDayGroup(
              dayLabel: entry.key,
              items: entry.value,
            ),
          ),
      ],
    );
  }

  List<MapEntry<String, List<TimelineItem>>> _groupedEntries(
    List<TimelineItem> items,
  ) {
    final map = <String, List<TimelineItem>>{};
    for (final item in items) {
      final day = item.createdAt.length >= 10
          ? item.createdAt.substring(0, 10)
          : item.createdAt;
      map.putIfAbsent(day, () => []).add(item);
    }
    return map.entries.toList();
  }
}

class _TimelineDayGroup extends StatelessWidget {
  const _TimelineDayGroup({required this.dayLabel, required this.items});

  final String dayLabel;
  final List<TimelineItem> items;

  @override
  Widget build(BuildContext context) {
    DateTime? parsed;
    try {
      parsed = DateTime.parse(dayLabel);
    } catch (_) {}
    final label = parsed != null ? _formatDay(parsed.toLocal()) : dayLabel;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.caption.copyWith(
              color: AppColors.secondary,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ...items.map((item) => _TimelineCard(item: item)),
        ],
      ),
    );
  }
}

class _TimelineCard extends StatelessWidget {
  const _TimelineCard({required this.item});

  final TimelineItem item;

  @override
  Widget build(BuildContext context) {
    final tone = StatusColors.toneForTimelineSeverity(item.severity);
    final colors = StatusColors.forTone(tone);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 6),
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: colors.foreground,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: colors.background,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: colors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.message,
                    style: AppTypography.body.copyWith(
                      color: AppColors.textPrimary,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    _subtitle,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.secondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String get _subtitle {
    final parts = <String>[];
    if (item.actor != null && item.actor!.name.isNotEmpty) {
      parts.add(item.actor!.name);
    }
    try {
      final dt = DateTime.parse(item.createdAt).toLocal();
      parts.add(_formatTime(dt));
    } catch (_) {}
    if (item.entityLabel != null && item.entityLabel!.isNotEmpty) {
      parts.add(item.entityLabel!);
    }
    return parts.join(' · ');
  }
}

String _formatDay(DateTime dt) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
}

String _formatTime(DateTime dt) {
  final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  final m = dt.minute.toString().padLeft(2, '0');
  final suffix = dt.hour >= 12 ? 'PM' : 'AM';
  return '$h:$m $suffix';
}
