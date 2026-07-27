import 'package:flutter/cupertino.dart';

import '../../../design_system/design_system.dart';
import '../../home/widgets/home_section_header.dart';
import '../models/resident_services_catalog.dart';
import '../utils/resident_service_visual.dart';

class ResidentServicesSection extends StatelessWidget {
  const ResidentServicesSection({
    super.key,
    required this.title,
    required this.services,
    required this.onOpen,
    this.onViewAll,
    this.emptyMessage = 'No services available',
  });

  final String title;
  final List<ResidentService> services;
  final void Function(String deepLink) onOpen;
  final VoidCallback? onViewAll;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    if (services.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomeSectionHeader(
          title: title,
          onViewAll: onViewAll,
        ),
        const SizedBox(height: AppSpacing.sm),
        ...List.generate(services.length, (index) {
          final service = services[index];
          return Padding(
            padding: EdgeInsets.only(
              bottom: index < services.length - 1 ? AppSpacing.sm : 0,
            ),
            child: ResidentServiceTile(
              service: service,
              onTap: () => onOpen(service.deepLink),
            ),
          );
        }),
      ],
    );
  }
}

class ResidentServiceTile extends StatelessWidget {
  const ResidentServiceTile({
    super.key,
    required this.service,
    required this.onTap,
  });

  final ResidentService service;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final visual = residentServiceVisual(service.id);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.border),
          boxShadow: AppShadows.sm,
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: visual.color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Icon(visual.icon, color: visual.color, size: 24),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    service.label,
                    style: AppTypography.title.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    service.subtitle,
                    style: AppTypography.bodySm.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              CupertinoIcons.chevron_right,
              size: 18,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class ResidentServicesIconGrid extends StatelessWidget {
  const ResidentServicesIconGrid({
    super.key,
    required this.title,
    required this.services,
    required this.onOpen,
    this.onViewAll,
    this.columns = 3,
  });

  final String title;
  final List<ResidentService> services;
  final void Function(String deepLink) onOpen;
  final VoidCallback? onViewAll;
  final int columns;

  @override
  Widget build(BuildContext context) {
    if (services.isEmpty) return const SizedBox.shrink();

    final rows = <List<ResidentService>>[];
    for (var i = 0; i < services.length; i += columns) {
      final end = i + columns > services.length ? services.length : i + columns;
      rows.add(services.sublist(i, end));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomeSectionHeader(
          title: title,
          onViewAll: onViewAll,
        ),
        const SizedBox(height: AppSpacing.md),
        for (var rowIndex = 0; rowIndex < rows.length; rowIndex++) ...[
          if (rowIndex > 0) const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var col = 0; col < columns; col++)
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                    child: col < rows[rowIndex].length
                        ? _ResidentServiceIconCell(
                            service: rows[rowIndex][col],
                            onTap: () => onOpen(rows[rowIndex][col].deepLink),
                          )
                        : const SizedBox.shrink(),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _ResidentServiceIconCell extends StatelessWidget {
  const _ResidentServiceIconCell({
    required this.service,
    required this.onTap,
  });

  final ResidentService service;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final visual = residentServiceVisual(service.id);

    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: Size.zero,
      onPressed: onTap,
      child: AspectRatio(
        aspectRatio: 1,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.border),
            boxShadow: AppShadows.sm,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: Center(
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: visual.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Icon(visual.icon, color: visual.color, size: 24),
                  ),
                ),
              ),
              Text(
                service.label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                  height: 1.15,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ResidentUnitServicesList extends StatelessWidget {
  const ResidentUnitServicesList({
    super.key,
    required this.services,
    required this.onOpen,
  });

  final List<ResidentService> services;
  final void Function(String deepLink) onOpen;

  @override
  Widget build(BuildContext context) {
    if (services.isEmpty) {
      return Text(
        'No unit services available for your account yet.',
        style: AppTypography.caption.copyWith(
          color: AppColors.textSecondary,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var index = 0; index < services.length; index++) ...[
          ResidentServiceTile(
            service: services[index],
            onTap: () => onOpen(services[index].deepLink),
          ),
          if (index < services.length - 1)
            const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}
