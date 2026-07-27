import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/loading_indicator.dart';
import '../models/lost_found_item.dart';
import '../services/lost_found_service.dart';
import '../widgets/lost_found_ui.dart';

class LostFoundDetailScreen extends ConsumerStatefulWidget {
  const LostFoundDetailScreen({required this.itemId, super.key});

  final String itemId;

  @override
  ConsumerState<LostFoundDetailScreen> createState() =>
      _LostFoundDetailScreenState();
}

class _LostFoundDetailScreenState extends ConsumerState<LostFoundDetailScreen> {
  LostFoundItem? _item;
  List<LostFoundTimelineEvent> _timeline = const [];
  bool _loading = true;
  bool _claiming = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final service = ref.read(lostFoundServiceProvider);
      final item = await service.fetchItem(widget.itemId);
      List<LostFoundTimelineEvent> timeline = const [];
      try {
        timeline = await service.fetchTimeline(widget.itemId);
      } catch (_) {
        timeline = const [];
      }

      if (!mounted) return;
      setState(() {
        _item = item;
        _timeline = timeline;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }

    if (!mounted) return;
    setState(() => _loading = false);
  }

  Future<void> _claim() async {
    if (_claiming) return;
    setState(() => _claiming = true);
    try {
      await ref.read(lostFoundServiceProvider).claimItem(widget.itemId);
      await _load();
    } finally {
      if (mounted) {
        setState(() => _claiming = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      navigationBar: CupertinoNavigationBar(
        backgroundColor: CupertinoColors.white.withValues(alpha: 0.92),
        middle: const Text('Item details'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => context.push(RoutePaths.myLostFound),
          child: const Text('Mine'),
        ),
      ),
      child: SafeArea(
        child: _loading
            ? const LoadingIndicator(message: 'Loading item…')
            : _error != null
            ? _DetailErrorState(message: _error!, onRetry: _load)
            : _item == null
            ? const SizedBox.shrink()
            : ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.xl,
                ),
                children: [
                  _DetailHero(item: _item!),
                  const SizedBox(height: AppSpacing.lg),
                  _DetailOverview(item: _item!),
                  const SizedBox(height: AppSpacing.lg),
                  if (_item!.photos.isNotEmpty)
                    _SectionBlock(
                      title: 'Photos',
                      child: SizedBox(
                        height: 154,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _item!.photos.length,
                          separatorBuilder: (context, separatorIndex) =>
                              const SizedBox(width: AppSpacing.sm),
                          itemBuilder: (context, index) {
                            final photo = _item!.photos[index];
                            return ClipRRect(
                              borderRadius: BorderRadius.circular(22),
                              child: SizedBox(
                                width: 154,
                                child: Image.network(
                                  photo.downloadUrl ?? '',
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Container(
                                      color: AppColors.surface,
                                      child: const Icon(
                                        CupertinoIcons.photo,
                                        size: 34,
                                        color: AppColors.textSecondary,
                                      ),
                                    );
                                  },
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  if (_item!.photos.isNotEmpty)
                    const SizedBox(height: AppSpacing.lg),
                  if (_item!.possibleMatches.isNotEmpty) ...[
                    _SectionBlock(
                      title: 'Possible matches',
                      child: Column(
                        children: [
                          for (var i = 0; i < _item!.possibleMatches.length; i++) ...[
                            _MatchCard(
                              match: _item!.possibleMatches[i],
                              onTap: _item!.possibleMatches[i].counterpart ==
                                      null
                                  ? null
                                  : () => context.push(
                                      RoutePaths.lostFoundDetail(
                                        _item!.possibleMatches[i].counterpart!.id,
                                      ),
                                    ),
                            ),
                            if (i != _item!.possibleMatches.length - 1)
                              const SizedBox(height: AppSpacing.sm),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  _SectionBlock(
                    title: 'Timeline',
                    child: _timeline.isEmpty
                        ? Text(
                            'Timeline will appear here as the request progresses.',
                            style: AppTypography.bodySm.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          )
                        : Column(
                            children: [
                              for (var i = 0; i < _timeline.length; i++) ...[
                                _TimelineRow(
                                  event: _timeline[i],
                                  isLast: i == _timeline.length - 1,
                                ),
                                if (i != _timeline.length - 1)
                                  const SizedBox(height: 10),
                              ],
                            ],
                          ),
                  ),
                  if (_item!.itemState == 'found' &&
                      _item!.status != 'claimed') ...[
                    const SizedBox(height: AppSpacing.lg),
                    CupertinoButton.filled(
                      onPressed: _claiming ? null : _claim,
                      child: Text(_claiming ? 'Claiming…' : 'Claim item'),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

class _DetailHero extends StatelessWidget {
  const _DetailHero({required this.item});

  final LostFoundItem item;

  @override
  Widget build(BuildContext context) {
    final accent = lostFoundAccent(item.itemState);
    final photoUrl = item.photos.isNotEmpty
        ? item.photos.first.downloadUrl
        : null;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 28,
            offset: Offset(0, 10),
            spreadRadius: -10,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Stack(
          children: [
            AspectRatio(
              aspectRatio: 1.45,
              child: photoUrl == null || photoUrl.isEmpty
                  ? Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            accent.withValues(alpha: 0.92),
                            const Color(0xFF101827),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                    )
                  : Image.network(
                      photoUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              accent.withValues(alpha: 0.92),
                              const Color(0xFF101827),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                      ),
                    ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF081120).withValues(alpha: 0.84),
                      const Color(0xFF081120).withValues(alpha: 0.25),
                      const Color(0xFF081120).withValues(alpha: 0.70),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.0, 0.45, 1.0],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.title.copyWith(
                                  color: CupertinoColors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 24,
                                  height: 1.1,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                item.location,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.bodySm.copyWith(
                                  color: CupertinoColors.white.withValues(
                                    alpha: 0.82,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        LostFoundStateChip(
                          itemState: item.itemState,
                          compact: false,
                        ),
                      ],
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        _HeroStat(
                          label: 'Reported',
                          value: formatLostFoundDateTime(item.reportedAt),
                        ),
                        const SizedBox(width: 10),
                        _HeroStat(
                          label: 'Status',
                          value: item.status.replaceAll('_', ' '),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailOverview extends StatelessWidget {
  const _DetailOverview({required this.item});

  final LostFoundItem item;

  @override
  Widget build(BuildContext context) {
    return _SectionBlock(
      title: 'Overview',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.description,
            style: AppTypography.body.copyWith(
              color: AppColors.textPrimary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _InfoChip(
                icon: CupertinoIcons.location_solid,
                label: item.location,
              ),
              _InfoChip(
                icon: CupertinoIcons.clock,
                label: formatLostFoundDateTime(item.reportedAt),
              ),
              _InfoChip(icon: CupertinoIcons.tag, label: item.itemType),
              _InfoChip(
                icon: CupertinoIcons.doc_text,
                label: item.status.replaceAll('_', ' '),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MatchCard extends StatelessWidget {
  const _MatchCard({required this.match, required this.onTap});

  final LostFoundMatch match;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final counterpart = match.counterpart;
    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                CupertinoIcons.arrow_2_squarepath,
                size: 20,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    counterpart?.title ?? 'Possible match',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.body.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${(match.confidenceScore * 100).toStringAsFixed(0)}% confidence',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              match.status.replaceAll('_', ' '),
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.event, required this.isLast});

  final LostFoundTimelineEvent event;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
            ),
            if (!isLast)
              Container(width: 2, height: 44, color: AppColors.border),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: -2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.label,
                  style: AppTypography.body.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (event.actorName != null || event.occurredAt != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    [
                      if (event.actorName != null) event.actorName!,
                      if (event.occurredAt != null)
                        formatLostFoundDateTime(event.occurredAt),
                    ].join(' · '),
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionBlock extends StatelessWidget {
  const _SectionBlock({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTypography.title.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.textSecondary),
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

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: CupertinoColors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(18),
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
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.body.copyWith(
                color: CupertinoColors.white,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailErrorState extends StatelessWidget {
  const _DetailErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: LostFoundEmptyStateCard(
          title: 'Could not load item',
          message: message,
          actionLabel: 'Try again',
          onAction: onRetry,
          icon: CupertinoIcons.exclamationmark_circle_fill,
        ),
      ),
    );
  }
}
