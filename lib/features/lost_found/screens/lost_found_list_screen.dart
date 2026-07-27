import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/loading_indicator.dart';
import '../models/lost_found_item.dart';
import '../services/lost_found_service.dart';
import '../widgets/lost_found_ui.dart';

final lostFoundItemsProvider = FutureProvider.autoDispose<List<LostFoundItem>>(
  (ref) => ref.read(lostFoundServiceProvider).fetchItems(),
);

enum _LostFoundFilter { all, lost, found }

class LostFoundListScreen extends ConsumerStatefulWidget {
  const LostFoundListScreen({super.key});

  @override
  ConsumerState<LostFoundListScreen> createState() =>
      _LostFoundListScreenState();
}

class _LostFoundListScreenState extends ConsumerState<LostFoundListScreen> {
  _LostFoundFilter _filter = _LostFoundFilter.all;

  @override
  Widget build(BuildContext context) {
    final itemsAsync = ref.watch(lostFoundItemsProvider);

    return CupertinoPageScaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      navigationBar: CupertinoNavigationBar(
        backgroundColor: CupertinoColors.white.withValues(alpha: 0.92),
        middle: const Text('Lost & Found'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => context.push(RoutePaths.myLostFound),
          child: const Text('Mine'),
        ),
      ),
      child: SafeArea(
        child: itemsAsync.when(
          loading: () => const LoadingIndicator(message: 'Loading items…'),
          error: (e, _) => _ListErrorState(
            message: e.toString(),
            onRetry: () => ref.invalidate(lostFoundItemsProvider),
          ),
          data: (items) {
            final filtered = _filteredItems(items);
            final lostCount = items
                .where((item) => item.itemState == 'lost')
                .length;
            final foundCount = items
                .where((item) => item.itemState == 'found')
                .length;

            return CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.lg,
                    0,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: _HeroHeader(
                      totalCount: items.length,
                      lostCount: lostCount,
                      foundCount: foundCount,
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    0,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: _ActionRow(
                      onLost: () => context.push(RoutePaths.newLostItem),
                      onFound: () => context.push(RoutePaths.newFoundItem),
                      onMine: () => context.push(RoutePaths.myLostFound),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    0,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: _FilterBar(
                      value: _filter,
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _filter = value);
                        }
                      },
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  sliver: filtered.isEmpty
                      ? SliverToBoxAdapter(
                          child: LostFoundEmptyStateCard(
                            title: 'Nothing here yet',
                            message:
                                'Be the first to report a lost item or mark a found item for the community.',
                            actionLabel: 'Report lost item',
                            onAction: () =>
                                context.push(RoutePaths.newLostItem),
                            icon: CupertinoIcons.cube_box_fill,
                          ),
                        )
                      : SliverList.separated(
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final item = filtered[index];
                            return LostFoundItemCard(
                              item: item,
                              onTap: () => context.push(
                                RoutePaths.lostFoundDetail(item.id),
                              ),
                            );
                          },
                          separatorBuilder: (context, separatorIndex) =>
                              const SizedBox(height: AppSpacing.md),
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  List<LostFoundItem> _filteredItems(List<LostFoundItem> items) {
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

    return switch (_filter) {
      _LostFoundFilter.all => sorted,
      _LostFoundFilter.lost =>
        sorted.where((item) => item.itemState == 'lost').toList(),
      _LostFoundFilter.found =>
        sorted.where((item) => item.itemState == 'found').toList(),
    };
  }
}

class _ListErrorState extends StatelessWidget {
  const _ListErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: LostFoundEmptyStateCard(
        title: 'Could not load items',
        message: message,
        actionLabel: 'Try again',
        onAction: onRetry,
        icon: CupertinoIcons.exclamationmark_triangle_fill,
      ),
    );
  }
}

class _HeroHeader extends StatelessWidget {
  const _HeroHeader({
    required this.totalCount,
    required this.lostCount,
    required this.foundCount,
  });

  final int totalCount;
  final int lostCount;
  final int foundCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          colors: [Color(0xFF111827), Color(0xFF274A86)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F000000),
            blurRadius: 28,
            offset: Offset(0, 12),
            spreadRadius: -8,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: CupertinoColors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  CupertinoIcons.search_circle_fill,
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
                      'Find what matters',
                      style: AppTypography.title.copyWith(
                        color: CupertinoColors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 22,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Report missing items and browse newly found items in one place.',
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
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _HeroStat(label: 'Total', value: '$totalCount'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _HeroStat(label: 'Lost', value: '$lostCount'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _HeroStat(label: 'Found', value: '$foundCount'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: CupertinoColors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: CupertinoColors.white.withValues(alpha: 0.12),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.caption.copyWith(
              color: CupertinoColors.white.withValues(alpha: 0.72),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTypography.title.copyWith(
              color: CupertinoColors.white,
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.onLost,
    required this.onFound,
    required this.onMine,
  });

  final VoidCallback onLost;
  final VoidCallback onFound;
  final VoidCallback onMine;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: CupertinoButton.filled(
            padding: const EdgeInsets.symmetric(vertical: 13),
            onPressed: onLost,
            child: const Text('Report lost'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: CupertinoButton(
            padding: const EdgeInsets.symmetric(vertical: 13),
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(999),
            onPressed: onFound,
            child: const Text('Report found'),
          ),
        ),
        const SizedBox(width: 10),
        CupertinoButton(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(999),
          onPressed: onMine,
          child: const Icon(CupertinoIcons.person_crop_circle, size: 20),
        ),
      ],
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({required this.value, required this.onChanged});

  final _LostFoundFilter value;
  final ValueChanged<_LostFoundFilter?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: CupertinoSlidingSegmentedControl<_LostFoundFilter>(
        groupValue: value,
        padding: const EdgeInsets.all(2),
        children: const {
          _LostFoundFilter.all: Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('All'),
          ),
          _LostFoundFilter.lost: Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('Lost'),
          ),
          _LostFoundFilter.found: Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('Found'),
          ),
        },
        onValueChanged: onChanged,
      ),
    );
  }
}
