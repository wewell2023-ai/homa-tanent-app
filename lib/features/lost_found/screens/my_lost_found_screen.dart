import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/loading_indicator.dart';
import '../models/lost_found_item.dart';
import '../services/lost_found_service.dart';
import '../widgets/lost_found_ui.dart';

final myLostFoundProvider = FutureProvider.autoDispose<List<LostFoundItem>>(
  (ref) => ref.read(lostFoundServiceProvider).fetchMyItems(),
);

class MyLostFoundScreen extends ConsumerWidget {
  const MyLostFoundScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemsAsync = ref.watch(myLostFoundProvider);

    return CupertinoPageScaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      navigationBar: const CupertinoNavigationBar(
        backgroundColor: CupertinoColors.white,
        middle: Text('My reports'),
      ),
      child: SafeArea(
        child: itemsAsync.when(
          loading: () => const LoadingIndicator(message: 'Loading reports…'),
          error: (e, _) => _MyLostFoundError(
            message: e.toString(),
            onRetry: () => ref.invalidate(myLostFoundProvider),
          ),
          data: (items) {
            final sorted = [...items]
              ..sort((a, b) {
                final aDate =
                    DateTime.tryParse(a.reportedAt) ??
                    DateTime.fromMillisecondsSinceEpoch(0);
                final bDate =
                    DateTime.tryParse(b.reportedAt) ??
                    DateTime.fromMillisecondsSinceEpoch(0);
                return bDate.compareTo(aDate);
              });

            return ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.xl,
              ),
              children: [
                _MyReportsHero(count: sorted.length),
                const SizedBox(height: AppSpacing.lg),
                if (sorted.isEmpty)
                  LostFoundEmptyStateCard(
                    title: 'No reports yet',
                    message:
                        'Your lost and found history will appear here once you create your first report.',
                    actionLabel: 'Report lost item',
                    onAction: () => context.push(RoutePaths.newLostItem),
                    icon: CupertinoIcons.cube_box_fill,
                  )
                else
                  Column(
                    children: [
                      for (var i = 0; i < sorted.length; i++) ...[
                        LostFoundItemCard(
                          item: sorted[i],
                          onTap: () => context.push(
                            RoutePaths.lostFoundDetail(sorted[i].id),
                          ),
                        ),
                        if (i != sorted.length - 1)
                          const SizedBox(height: AppSpacing.md),
                      ],
                    ],
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MyReportsHero extends StatelessWidget {
  const _MyReportsHero({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          colors: [Color(0xFF111827), Color(0xFF3751A6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 26,
            offset: Offset(0, 12),
            spreadRadius: -8,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: CupertinoColors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              CupertinoIcons.doc_text_fill,
              color: CupertinoColors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your reports',
                  style: AppTypography.title.copyWith(
                    color: CupertinoColors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 22,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  count == 0
                      ? 'Track every lost and found item you create in one place.'
                      : '$count active report${count == 1 ? '' : 's'} and history items.',
                  style: AppTypography.bodySm.copyWith(
                    color: CupertinoColors.white.withValues(alpha: 0.78),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MyLostFoundError extends StatelessWidget {
  const _MyLostFoundError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: LostFoundEmptyStateCard(
        title: 'Could not load your reports',
        message: message,
        actionLabel: 'Try again',
        onAction: onRetry,
        icon: CupertinoIcons.exclamationmark_triangle_fill,
      ),
    );
  }
}
