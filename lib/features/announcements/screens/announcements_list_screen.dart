import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../../home/providers/home_providers.dart';
import '../services/announcements_service.dart';
import '../widgets/announcement_badges.dart';

class AnnouncementsListScreen extends ConsumerWidget {
  const AnnouncementsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final announcementsAsync = ref.watch(residentAnnouncementsProvider);

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Building updates'),
      ),
      child: SafeArea(
        child: announcementsAsync.when(
          loading: () => const LoadingIndicator(message: 'Loading updates…'),
          error: (error, _) => ErrorState(
            message: error.toString(),
            onRetry: () => ref.invalidate(residentAnnouncementsProvider),
          ),
          data: (announcements) {
            if (announcements.isEmpty) {
              return const EmptyState(
                title: 'No updates yet',
                message:
                    'Building announcements and notices will appear here.',
                icon: CupertinoIcons.news,
              );
            }

            final sorted = [...announcements]
              ..sort((a, b) {
                final aTime =
                    DateTime.tryParse(a.startsAt ?? a.createdAt ?? '');
                final bTime =
                    DateTime.tryParse(b.startsAt ?? b.createdAt ?? '');
                if (aTime == null || bTime == null) return 0;
                return bTime.compareTo(aTime);
              });

            return ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.md),
              itemCount: sorted.length,
              separatorBuilder: (context, _) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, index) {
                final item = sorted[index];
                return _AnnouncementListTile(
                  announcement: item,
                  onTap: () => context.push(
                    RoutePaths.announcementDetailPath(item.id),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _AnnouncementListTile extends StatelessWidget {
  const _AnnouncementListTile({
    required this.announcement,
    required this.onTap,
  });

  final BuildingAnnouncement announcement;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final timeLabel = formatAnnouncementTime(
      announcement.startsAt ?? announcement.createdAt,
    );

    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AnnouncementTypeBadge(type: announcement.type),
                const Spacer(),
                if (announcement.pinned)
                  const Icon(
                    CupertinoIcons.pin_fill,
                    size: 14,
                    color: AppColors.textSecondary,
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              announcement.title,
              style: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
            ),
            if (announcement.preview != null &&
                announcement.preview!.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                _announcementPreviewText(announcement.preview!),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            if (timeLabel.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                timeLabel,
                style: AppTypography.caption.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

String _announcementPreviewText(String text) {
  final normalized = text.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (normalized.length <= 96) return normalized;
  return '${normalized.substring(0, 96).trimRight()}…';
}
