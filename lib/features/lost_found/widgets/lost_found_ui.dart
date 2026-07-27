import 'package:flutter/cupertino.dart';

import '../../../design_system/design_system.dart';
import '../models/lost_found_item.dart';

Color lostFoundAccent(String itemState) {
  return switch (itemState.toLowerCase()) {
    'lost' => const Color(0xFFE4572E),
    'found' => const Color(0xFF2563EB),
    'claimed' => const Color(0xFF16A34A),
    _ => AppColors.accent,
  };
}

String formatLostFoundDateTime(String? value) {
  final date = DateTime.tryParse(value ?? '')?.toLocal();
  if (date == null) return 'Recently';
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final yesterday = today.subtract(const Duration(days: 1));
  final dateOnly = DateTime(date.year, date.month, date.day);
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
  if (dateOnly == today) {
    return 'Today, ${_hourMinute(date)}';
  }
  if (dateOnly == yesterday) {
    return 'Yesterday, ${_hourMinute(date)}';
  }
  return '${months[date.month - 1]} ${date.day}, ${_hourMinute(date)}';
}

String _hourMinute(DateTime date) {
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final minute = date.minute.toString().padLeft(2, '0');
  final period = date.hour >= 12 ? 'PM' : 'AM';
  if (minute == '00') return '$hour $period';
  return '$hour:$minute $period';
}

class LostFoundStateChip extends StatelessWidget {
  const LostFoundStateChip({
    super.key,
    required this.itemState,
    this.compact = false,
  });

  final String itemState;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final accent = lostFoundAccent(itemState);
    final label = switch (itemState.toLowerCase()) {
      'lost' => 'Lost',
      'found' => 'Found',
      'claimed' => 'Claimed',
      _ => itemState.isEmpty ? 'Item' : itemState,
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: AppTypography.caption.copyWith(
          color: accent,
          fontWeight: FontWeight.w800,
          fontSize: compact ? 10.5 : 11,
        ),
      ),
    );
  }
}

class LostFoundItemCard extends StatelessWidget {
  const LostFoundItemCard({
    super.key,
    required this.item,
    required this.onTap,
    this.compact = false,
  });

  final LostFoundItem item;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final accent = lostFoundAccent(item.itemState);
    final photoUrl = item.photos.isNotEmpty
        ? item.photos.first.downloadUrl
        : null;

    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: onTap,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(compact ? 14 : 16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(compact ? 22 : 26),
          border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 18,
              offset: Offset(0, 6),
              spreadRadius: -6,
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _LostFoundThumb(
              photoUrl: photoUrl,
              accent: accent,
              itemState: item.itemState,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              (compact
                                      ? AppTypography.body
                                      : AppTypography.title)
                                  .copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: compact ? 15 : 17,
                                  ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      LostFoundStateChip(
                        itemState: item.itemState,
                        compact: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.description,
                    maxLines: compact ? 2 : 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySm.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _MetaPill(
                        icon: CupertinoIcons.location_solid,
                        label: item.location,
                      ),
                      _MetaPill(
                        icon: CupertinoIcons.clock,
                        label: formatLostFoundDateTime(item.reportedAt),
                      ),
                      if (item.possibleMatches.isNotEmpty)
                        _MetaPill(
                          icon: CupertinoIcons.arrow_2_squarepath,
                          label:
                              '${item.possibleMatches.length} possible match${item.possibleMatches.length == 1 ? '' : 'es'}',
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              CupertinoIcons.chevron_right,
              size: 18,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _LostFoundThumb extends StatelessWidget {
  const _LostFoundThumb({
    required this.photoUrl,
    required this.accent,
    required this.itemState,
  });

  final String? photoUrl;
  final Color accent;
  final String itemState;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 86,
      height: 86,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [
            accent.withValues(alpha: 0.22),
            accent.withValues(alpha: 0.08),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: photoUrl == null || photoUrl!.isEmpty
          ? Stack(
              fit: StackFit.expand,
              children: [
                Center(
                  child: Icon(
                    itemState.toLowerCase() == 'found'
                        ? CupertinoIcons.search_circle_fill
                        : CupertinoIcons.search,
                    size: 42,
                    color: accent.withValues(alpha: 0.9),
                  ),
                ),
                Align(
                  alignment: Alignment.bottomRight,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: CupertinoColors.white.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ],
            )
          : Image.network(
              photoUrl!,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Center(
                child: Icon(
                  CupertinoIcons.photo,
                  size: 34,
                  color: accent.withValues(alpha: 0.8),
                ),
              ),
            ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.textSecondary),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class LostFoundEmptyStateCard extends StatelessWidget {
  const LostFoundEmptyStateCard({
    super.key,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
    required this.icon,
  });

  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.accent.withValues(alpha: 0.20),
                  AppColors.primary.withValues(alpha: 0.10),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Icon(icon, color: AppColors.primary, size: 30),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTypography.title.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTypography.bodySm.copyWith(
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          CupertinoButton.filled(
            onPressed: onAction,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            borderRadius: BorderRadius.circular(999),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}
