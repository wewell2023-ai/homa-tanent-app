import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../widgets/authenticated_document_image.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../services/announcements_service.dart';
import '../widgets/announcement_badges.dart';

final announcementDetailProvider = FutureProvider.autoDispose
    .family<BuildingAnnouncement, String>((ref, id) async {
  return ref.read(announcementsServiceProvider).getById(id);
});

class AnnouncementDetailScreen extends ConsumerWidget {
  const AnnouncementDetailScreen({super.key, required this.announcementId});

  final String announcementId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncAnnouncement =
        ref.watch(announcementDetailProvider(announcementId));

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Announcement'),
      ),
      child: SafeArea(
        child: asyncAnnouncement.when(
          loading: () => const LoadingIndicator(message: 'Loading announcement…'),
          error: (error, _) => ErrorState(
            message: error.toString(),
            onRetry: () =>
                ref.invalidate(announcementDetailProvider(announcementId)),
          ),
          data: (announcement) => ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                children: [
                  AnnouncementTypeBadge(type: announcement.type),
                  const Spacer(),
                  if (announcement.isScheduled && announcement.startsAt != null)
                    AnnouncementScheduledBadge(startsAt: announcement.startsAt!)
                  else
                    AnnouncementPriorityBadge(priority: announcement.priority),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                announcement.title,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              if (announcement.creatorName != null)
                Text(
                  'Posted by ${announcement.creatorName}',
                  style: const TextStyle(
                    color: CupertinoColors.secondaryLabel,
                    fontSize: 14,
                  ),
                ),
              if (announcement.createdAt != null) ...[
                const SizedBox(height: 4),
                Text(
                  formatAnnouncementTime(announcement.createdAt),
                  style: const TextStyle(
                    color: CupertinoColors.secondaryLabel,
                    fontSize: 14,
                  ),
                ),
              ],
              if (announcement.expiresAt != null) ...[
                const SizedBox(height: 4),
                Text(
                  'Ends ${formatAnnouncementTime(announcement.expiresAt)}',
                  style: const TextStyle(
                    color: CupertinoColors.secondaryLabel,
                    fontSize: 14,
                  ),
                ),
              ],
              const SizedBox(height: 24),
              Text(
                announcement.body,
                style: const TextStyle(fontSize: 16, height: 1.5),
              ),
              if (announcement.attachments.isNotEmpty) ...[
                const SizedBox(height: 24),
                const Text(
                  'Photos',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                ...announcement.attachments.map(
                  (attachment) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AuthenticatedDocumentImage(
                      url: attachment.fileUrl,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
