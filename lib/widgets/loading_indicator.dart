import 'package:flutter/cupertino.dart';

import '../design_system/design_system.dart';
import 'skeleton_loader.dart';

enum LoadingVariant {
  spinner,
  skeletonList,
  skeletonPage,
  skeletonCard,
  skeletonHero,
  skeletonMetrics,
  skeletonAnnouncement,
  skeletonCalendar,
  skeletonConversations,
}

class LoadingIndicator extends StatelessWidget {
  const LoadingIndicator({
    super.key,
    this.message,
    this.variant = LoadingVariant.skeletonList,
    this.skeletonRows = 5,
  });

  final String? message;
  final LoadingVariant variant;
  final int skeletonRows;

  @override
  Widget build(BuildContext context) {
    final skeleton = switch (variant) {
      LoadingVariant.skeletonPage => const SkeletonPage(),
      LoadingVariant.skeletonCard => const SkeletonAppCard(),
      LoadingVariant.skeletonHero => const SkeletonHero(),
      LoadingVariant.skeletonMetrics => const SkeletonMetricsRow(),
      LoadingVariant.skeletonAnnouncement => const SkeletonAnnouncementCard(),
      LoadingVariant.skeletonCalendar => const SkeletonCalendar(),
      LoadingVariant.skeletonConversations =>
        SkeletonConversationList(rows: skeletonRows),
      LoadingVariant.skeletonList => SkeletonList(rows: skeletonRows),
      LoadingVariant.spinner => null,
    };

    if (skeleton != null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          skeleton,
          if (message != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: AppTypography.secondary.copyWith(
                color: AppColors.secondary,
              ),
            ),
          ],
        ],
      );
    }

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CupertinoActivityIndicator(radius: 14),
          if (message != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              message!,
              style: AppTypography.secondary.copyWith(
                color: AppColors.secondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
