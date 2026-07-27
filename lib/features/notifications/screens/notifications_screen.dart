import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../../../services/push/app_badge_service.dart';
import '../../../services/push/deep_link_navigator.dart';
import '../../../core/cache/operational_cache.dart';
import '../../../core/cache/operational_fetch.dart';
import '../../../core/cache/stale_data_provider.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/stale_data_banner.dart';
import '../../../widgets/loading_indicator.dart';
import '../providers/notifications_provider.dart';
import '../services/notifications_service.dart';
import '../widgets/notification_type_icon.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.invalidate(unreadNotificationsCountProvider);
      ref.read(appBadgeServiceProvider).syncFromServer();
    });
  }

  @override
  Widget build(BuildContext context) {
    final notificationsAsync = ref.watch(notificationsListProvider);
    final isStale = ref.watch(staleDataFlagsProvider).contains(
          OperationalCacheKeys.notifications,
        );

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Alerts'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: () => _markAllRead(context),
              child: const Text('Read all'),
            ),
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: () => context.push(RoutePaths.notificationSettings),
              child: const Icon(CupertinoIcons.gear),
            ),
          ],
        ),
      ),
      child: SafeArea(
        child: notificationsAsync.when(
          loading: () => const LoadingIndicator(message: 'Loading alerts…'),
          error: (e, _) => ErrorState(
            message: operationalErrorMessage(e, showingStale: isStale),
            onRetry: () => ref.invalidate(notificationsListProvider),
          ),
          data: (items) {
            if (items.isEmpty) {
              return const EmptyState(
                title: 'No alerts yet',
                message:
                    'Building updates, maintenance, and reservations will appear here.',
                icon: CupertinoIcons.bell,
              );
            }

            final sections = _groupByDate(items);

            return CustomScrollView(
              key: const PageStorageKey('notifications_list'),
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              slivers: [
                if (isStale)
                  const SliverToBoxAdapter(child: StaleDataBanner()),
                CupertinoSliverRefreshControl(
                  onRefresh: () async {
                    ref.invalidate(notificationsListProvider);
                    ref.invalidate(unreadNotificationsCountProvider);
                    await ref.read(notificationsListProvider.future);
                    await ref.read(appBadgeServiceProvider).syncFromServer();
                  },
                ),
                for (final section in sections) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.md,
                        AppSpacing.lg,
                        AppSpacing.sm,
                      ),
                      child: Text(
                        section.label,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final item = section.items[index];
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.lg,
                            0,
                            AppSpacing.lg,
                            AppSpacing.sm,
                          ),
                          child: _NotificationTile(
                            notification: item,
                            onTap: () => _openNotification(context, item),
                            onDismissed: () => _markRead(item),
                          ),
                        );
                      },
                      childCount: section.items.length,
                    ),
                  ),
                ],
                const SliverPadding(padding: EdgeInsets.only(bottom: AppSpacing.lg)),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _markAllRead(BuildContext context) async {
    await ref.read(notificationsServiceProvider).markAllAsRead();
    ref.invalidate(notificationsListProvider);
    ref.invalidate(unreadNotificationsCountProvider);
    await ref.read(appBadgeServiceProvider).syncFromServer();
  }

  Future<void> _markRead(AppNotification item) async {
    if (!item.isRead) {
      await ref.read(notificationsServiceProvider).markAsRead(item.id);
      ref.invalidate(notificationsListProvider);
      ref.invalidate(unreadNotificationsCountProvider);
      await ref.read(appBadgeServiceProvider).syncFromServer();
    }
  }

  Future<void> _openNotification(BuildContext context, AppNotification item) async {
    await _markRead(item);

    final deepLink = item.deepLink;
    if (deepLink == null || deepLink.isEmpty || !context.mounted) return;

    await ref.read(deepLinkNavigatorProvider).navigateWhenReady(
          GoRouter.of(context),
          deepLink,
        );
  }

  List<_NotificationSection> _groupByDate(List<AppNotification> items) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    final todayItems = <AppNotification>[];
    final yesterdayItems = <AppNotification>[];
    final earlierItems = <AppNotification>[];

    for (final item in items) {
      final created = DateTime.tryParse(item.createdAt ?? '');
      if (created == null) {
        earlierItems.add(item);
        continue;
      }
      final day = DateTime(created.year, created.month, created.day);
      if (!day.isBefore(today)) {
        todayItems.add(item);
      } else if (!day.isBefore(yesterday)) {
        yesterdayItems.add(item);
      } else {
        earlierItems.add(item);
      }
    }

    final sections = <_NotificationSection>[];
    if (todayItems.isNotEmpty) {
      sections.add(_NotificationSection('Today', todayItems));
    }
    if (yesterdayItems.isNotEmpty) {
      sections.add(_NotificationSection('Yesterday', yesterdayItems));
    }
    if (earlierItems.isNotEmpty) {
      sections.add(_NotificationSection('Earlier', earlierItems));
    }
    return sections;
  }
}

class _NotificationSection {
  const _NotificationSection(this.label, this.items);

  final String label;
  final List<AppNotification> items;
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.notification,
    required this.onTap,
    required this.onDismissed,
  });

  final AppNotification notification;
  final VoidCallback onTap;
  final VoidCallback onDismissed;

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey(notification.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: const Text('Mark read'),
      ),
      onDismissed: (_) => onDismissed(),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: notification.isRead
                ? AppColors.surface
                : AppColors.accent.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NotificationTypeIcon(type: notification.type),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: AppTypography.title.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: notification.isRead
                                  ? FontWeight.w600
                                  : FontWeight.w700,
                            ),
                          ),
                        ),
                        if (!notification.isRead)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      notification.body,
                      style: AppTypography.bodySm.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
