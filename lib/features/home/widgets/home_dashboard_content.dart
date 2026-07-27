import 'package:flutter/cupertino.dart';

import '../../../design_system/design_system.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/app_shimmer.dart';
import '../../../widgets/skeleton_loader.dart';
import '../models/resident_dashboard.dart';
import 'home_section_header.dart';

class HomeActionCenter extends StatelessWidget {
  const HomeActionCenter({
    super.key,
    required this.actions,
    required this.onNavigate,
  });

  final List<DashboardAction> actions;
  final void Function(String deepLink) onNavigate;

  @override
  Widget build(BuildContext context) {
    if (actions.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const HomeSectionHeader(title: 'Action center'),
        const SizedBox(height: AppSpacing.md),
        ...actions
            .take(5)
            .map(
              (action) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: AppCard(
                  onTap: action.deepLink.isEmpty
                      ? null
                      : () => onNavigate(action.deepLink),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: action.priority == 'high'
                              ? const Color(0xFFFFF0EE)
                              : const Color(0xFFEAF1FF),
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          border: Border.all(
                            color: action.priority == 'high'
                                ? const Color(0xFFFFD6D0)
                                : const Color(0xFFD7E5FF),
                          ),
                        ),
                        child: Icon(
                          _iconForAction(action.type),
                          size: 17,
                          color: action.priority == 'high'
                              ? const Color(0xFFFF453A)
                              : const Color(0xFF2E6BFF),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              action.title,
                              style: AppTypography.body.copyWith(
                                color: const Color(0xFF111318),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (action.subtitle != null &&
                                action.subtitle!.isNotEmpty)
                              Text(
                                action.subtitle!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.caption.copyWith(
                                  color: const Color(0xFF5D6573),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const Icon(
                        CupertinoIcons.chevron_right,
                        size: 18,
                        color: Color(0xFF5D6573),
                      ),
                    ],
                  ),
                ),
              ),
            ),
      ],
    );
  }

  IconData _iconForAction(String type) {
    return switch (type) {
      'complete_verification' => CupertinoIcons.shield,
      'respond_to_conversation' => CupertinoIcons.chat_bubble_2,
      'pay_invoice' => CupertinoIcons.money_dollar_circle,
      'pending_unit_claim' => CupertinoIcons.clock,
      'accept_household_invite' => CupertinoIcons.person_2,
      _ => CupertinoIcons.exclamationmark_circle,
    };
  }
}

class HomeDashboardSections extends StatelessWidget {
  const HomeDashboardSections({
    super.key,
    required this.sections,
    required this.onNavigate,
  });

  final ResidentDashboardSections sections;
  final void Function(String deepLink) onNavigate;

  @override
  Widget build(BuildContext context) {
    return _BillingSection(
      section: sections.billingSummary,
      onNavigate: onNavigate,
    );
  }
}

class _BillingSection extends StatelessWidget {
  const _BillingSection({required this.section, required this.onNavigate});

  final BillingDashboardSection section;
  final void Function(String deepLink) onNavigate;

  @override
  Widget build(BuildContext context) {
    final balance = section.outstandingBalance;
    final formatted = balance > 0
        ? '${section.currency} ${balance.toStringAsFixed(2)}'
        : 'No balance due';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomeSectionHeader(
          title: 'Billing summary',
          onViewAll: () => onNavigate(section.deepLink),
        ),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          onTap: () => onNavigate(section.deepLink),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                formatted,
                style: AppTypography.title.copyWith(
                  color: const Color(0xFF111318),
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '${section.count} open invoice${section.count == 1 ? '' : 's'}',
                style: AppTypography.caption.copyWith(
                  color: const Color(0xFF5D6573),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class HomeDashboardSkeleton extends StatelessWidget {
  const HomeDashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SkeletonHero(),
        SizedBox(height: AppSpacing.lg),
        _SectionHeaderSkeleton(width: 128),
        SizedBox(height: AppSpacing.md),
        _QuickActionsSkeletonGrid(),
        SizedBox(height: AppSpacing.xl),
        _SectionHeaderSkeleton(width: 144),
        SizedBox(height: AppSpacing.md),
        SkeletonAnnouncementCard(),
        SizedBox(height: AppSpacing.xl),
        _SectionHeaderSkeleton(width: 120),
        SizedBox(height: AppSpacing.md),
        _SectionCardsSkeleton(count: 3, cardHeight: 86),
        SizedBox(height: AppSpacing.xl),
        _SectionHeaderSkeleton(width: 176),
        SizedBox(height: AppSpacing.md),
        _SectionCardsSkeleton(count: 2, cardHeight: 86),
        SizedBox(height: AppSpacing.xl),
        _SectionHeaderSkeleton(width: 164),
        SizedBox(height: AppSpacing.md),
        _SectionCardsSkeleton(count: 2, cardHeight: 86),
      ],
    );
  }
}

class _SectionHeaderSkeleton extends StatelessWidget {
  const _SectionHeaderSkeleton({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    return AppShimmer.wrap(
      child: Row(
        children: [
          SkeletonBox(width: 34, height: 34, radius: AppRadius.md),
          const SizedBox(width: AppSpacing.sm),
          SkeletonBox(width: width, height: 18),
          const Spacer(),
          SkeletonBox(width: 62, height: 12),
        ],
      ),
    );
  }
}

class _QuickActionsSkeletonGrid extends StatelessWidget {
  const _QuickActionsSkeletonGrid();

  @override
  Widget build(BuildContext context) {
    return AppShimmer.wrap(
      child: Column(
        children: [
          for (var row = 0; row < 3; row++) ...[
            IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: SkeletonAppCard(
                      height: 120,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          SkeletonBox(width: 44, height: 44, radius: AppRadius.sm),
                          SizedBox(height: AppSpacing.sm),
                          SkeletonBox(width: 112, height: 14),
                          SizedBox(height: AppSpacing.xs),
                          SkeletonBox(width: 72, height: 12),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: SkeletonAppCard(
                      height: 120,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          SkeletonBox(width: 44, height: 44, radius: AppRadius.sm),
                          SizedBox(height: AppSpacing.sm),
                          SkeletonBox(width: 96, height: 14),
                          SizedBox(height: AppSpacing.xs),
                          SkeletonBox(width: 80, height: 12),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (row != 2) const SizedBox(height: AppSpacing.md),
          ],
        ],
      ),
    );
  }
}

class _SectionCardsSkeleton extends StatelessWidget {
  const _SectionCardsSkeleton({
    required this.count,
    required this.cardHeight,
  });

  final int count;
  final double cardHeight;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < count; i++) ...[
          SkeletonAppCard(height: cardHeight),
          if (i != count - 1) const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}
