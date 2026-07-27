import 'package:flutter/cupertino.dart';

import '../design_system/design_system.dart';
import 'app_card.dart';
import 'app_shimmer.dart';

/// Shimmer skeleton placeholders for cards, lists, and full pages.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height = 14,
    this.radius = AppRadius.sm,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return AppShimmer.box(width: width, height: height, radius: radius);
  }
}

class SkeletonAppCard extends StatelessWidget {
  const SkeletonAppCard({
    super.key,
    this.height,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.child,
  });

  final double? height;
  final EdgeInsetsGeometry padding;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return AppShimmer.wrap(
      child: AppCard(
        padding: padding,
        child: SizedBox(
          height: height,
          width: double.infinity,
          child:
              child ??
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 140, height: 16),
                  SizedBox(height: AppSpacing.sm),
                  SkeletonBox(width: double.infinity, height: 12),
                  SizedBox(height: AppSpacing.xs),
                  SkeletonBox(width: 200, height: 12),
                ],
              ),
        ),
      ),
    );
  }
}

class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.rows = 5, this.itemHeight = 72});

  final int rows;
  final double itemHeight;

  @override
  Widget build(BuildContext context) {
    return AppShimmer.wrap(
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        itemCount: rows,
        separatorBuilder: (context, _) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (context, _) => Container(
          height: itemHeight,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: AppSurfaces.cardDecoration(),
          child: const Row(
            children: [
              SkeletonBox(width: 40, height: 40, radius: AppRadius.md),
              SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SkeletonBox(width: 160, height: 14),
                    SizedBox(height: AppSpacing.sm),
                    SkeletonBox(width: 100, height: 12),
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

class SkeletonTimeline extends StatelessWidget {
  const SkeletonTimeline({super.key, this.rows = 4});

  final int rows;

  @override
  Widget build(BuildContext context) {
    return AppShimmer.wrap(
      child: Column(
        children: List.generate(rows, (i) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SkeletonBox(width: 8, height: 8, radius: 4),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: AppSurfaces.cardDecoration(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SkeletonBox(
                          width: i.isEven ? double.infinity : 200,
                          height: 14,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        const SkeletonBox(width: 120, height: 11),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class SkeletonPage extends StatelessWidget {
  const SkeletonPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBox(width: 200, height: 22),
          SizedBox(height: AppSpacing.sm),
          SkeletonBox(width: 140, height: 14),
          SizedBox(height: AppSpacing.lg),
          SkeletonList(rows: 4),
        ],
      ),
    );
  }
}

class SkeletonMetricsRow extends StatelessWidget {
  const SkeletonMetricsRow({super.key, this.count = 3});

  final int count;

  @override
  Widget build(BuildContext context) {
    return AppShimmer.wrap(
      child: Row(
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Container(
                height: 100,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(width: 32, height: 32, radius: AppRadius.sm),
                    Spacer(),
                    SkeletonBox(width: 48, height: 18),
                    SizedBox(height: AppSpacing.xs),
                    SkeletonBox(width: 64, height: 11),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class SkeletonHero extends StatelessWidget {
  const SkeletonHero({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return AppShimmer.wrap(
          child: AspectRatio(
            aspectRatio: 16 / 10,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFFE8ECF0), Color(0xFFF4F7FA)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Positioned.fill(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.topLeft,
                          child: SizedBox(
                            width: constraints.maxWidth - (AppSpacing.md * 2),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  children: [
                                    const SkeletonBox(width: 132, height: 18),
                                    const Spacer(),
                                    const SkeletonBox(
                                      width: 28,
                                      height: 28,
                                      radius: AppRadius.md,
                                    ),
                                    const SizedBox(width: 10),
                                    const SkeletonBox(
                                      width: 28,
                                      height: 28,
                                      radius: AppRadius.md,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                const SkeletonBox(width: 176, height: 28),
                                const SizedBox(height: AppSpacing.sm),
                                const SkeletonBox(width: 118, height: 18),
                                const SizedBox(height: AppSpacing.lg),
                                const SkeletonBox(width: 104, height: 18),
                                const SizedBox(height: 6),
                                const SkeletonBox(width: 64, height: 36),
                                const SizedBox(height: AppSpacing.lg),
                                Row(
                                  children: [
                                    const SkeletonBox(
                                      width: 48,
                                      height: 48,
                                      radius: AppRadius.md,
                                    ),
                                    const SizedBox(width: AppSpacing.md),
                                    const Expanded(
                                      child: SkeletonBox(
                                        width: double.infinity,
                                        height: 54,
                                        radius: AppRadius.md,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: -4,
                      bottom: -10,
                      child: SizedBox(
                        width: 160,
                        height: 160,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppShimmer.blockColor,
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class SkeletonAnnouncementCard extends StatelessWidget {
  const SkeletonAnnouncementCard({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShimmer.wrap(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonBox(width: 76, height: 76, radius: AppRadius.md),
            SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 80, height: 10),
                  SizedBox(height: AppSpacing.sm),
                  SkeletonBox(width: double.infinity, height: 16),
                  SizedBox(height: AppSpacing.xs),
                  SkeletonBox(width: double.infinity, height: 12),
                  SizedBox(height: AppSpacing.sm),
                  SkeletonBox(width: 120, height: 10),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SkeletonCalendar extends StatelessWidget {
  const SkeletonCalendar({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShimmer.wrap(
      child: Column(
        children: [
          const Row(
            children: [
              SkeletonBox(width: 100, height: 16),
              Spacer(),
              SkeletonBox(width: 72, height: 28, radius: AppRadius.md),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: List.generate(
              7,
              (_) => const Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 2),
                  child: SkeletonBox(height: 10),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: 1.1,
            ),
            itemCount: 35,
            itemBuilder: (context, _) =>
                const SkeletonBox(height: 36, radius: AppRadius.sm),
          ),
        ],
      ),
    );
  }
}

class SkeletonConversationList extends StatelessWidget {
  const SkeletonConversationList({super.key, this.rows = 6});

  final int rows;

  @override
  Widget build(BuildContext context) {
    return SkeletonList(rows: rows, itemHeight: 80);
  }
}
