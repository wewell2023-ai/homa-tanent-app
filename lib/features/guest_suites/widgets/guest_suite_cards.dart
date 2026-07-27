import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../models/guest_suite.dart';

class GuestSuiteListCard extends StatelessWidget {
  const GuestSuiteListCard({super.key, required this.suite});

  final GuestSuite suite;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.border),
        boxShadow: const [],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 190,
              child: Stack(
                children: [
                  Positioned.fill(child: GuestSuitePhoto(url: suite.photoUrl)),
                  Positioned(
                    top: 14,
                    left: 14,
                    child: GuestSuiteAvailabilityBadge(available: suite.available),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    suite.name,
                    style: AppTypography.title.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      GuestSuiteMetaTile(
                        icon: CupertinoIcons.person_2_fill,
                        label: 'Capacity',
                        value: '${suite.capacity}',
                      ),
                      GuestSuiteMetaTile(
                        icon: CupertinoIcons.bed_double_fill,
                        label: 'Bedrooms',
                        value: '${suite.bedrooms}',
                      ),
                      GuestSuiteMetaTile(
                        icon: CupertinoIcons.drop_fill,
                        label: 'Bathrooms',
                        value: '${suite.bathrooms}',
                      ),
                      GuestSuiteMetaTile(
                        icon: CupertinoIcons.money_dollar_circle_fill,
                        label: 'Nightly rate',
                        value: formatGuestSuiteMoney(suite.nightlyRate),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: CupertinoButton.filled(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          borderRadius: BorderRadius.circular(999),
                          onPressed: suite.available
                              ? () => context.push(
                                  RoutePaths.guestSuiteReservePath(suite.id),
                                )
                              : null,
                          child: const Text('Reserve'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      CupertinoButton(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        color: AppColors.muted,
                        borderRadius: BorderRadius.circular(999),
                        onPressed: () => context.push(
                          RoutePaths.guestSuiteDetailPath(suite.id),
                        ),
                        child: const Text(
                          'Details',
                          style: TextStyle(color: AppColors.primary),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class GuestSuitePhoto extends StatelessWidget {
  const GuestSuitePhoto({
    super.key,
    required this.url,
    this.height,
    this.fit = BoxFit.cover,
  });

  final String url;
  final double? height;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) {
      return Container(
        height: height,
        color: AppColors.muted,
        child: const Center(
          child: Icon(
            CupertinoIcons.bed_double_fill,
            size: 54,
            color: AppColors.textSecondary,
          ),
        ),
      );
    }
    return CachedNetworkImage(
      imageUrl: url,
      height: height,
      width: double.infinity,
      fit: fit,
    );
  }
}

class GuestSuiteAvailabilityBadge extends StatelessWidget {
  const GuestSuiteAvailabilityBadge({super.key, required this.available});

  final bool available;

  @override
  Widget build(BuildContext context) {
    final color = available ? AppColors.success : AppColors.warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: CupertinoColors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        available ? 'Available' : 'Unavailable',
        style: AppTypography.caption.copyWith(
          color: color,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class GuestSuiteMetaTile extends StatelessWidget {
  const GuestSuiteMetaTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 132,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.muted,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(icon, size: 17, color: AppColors.textSecondary),
            const SizedBox(width: 7),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.label.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class GuestSuiteSectionHeader extends StatelessWidget {
  const GuestSuiteSectionHeader({
    super.key,
    required this.title,
    this.subtitle = '',
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTypography.title.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.2,
          ),
        ),
        if (subtitle.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: AppTypography.bodySm.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}
