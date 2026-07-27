import 'package:flutter/cupertino.dart';

import '../../../design_system/design_system.dart';
import '../config/building_amenities.dart';

class BuildingAmenityIconsRow extends StatelessWidget {
  const BuildingAmenityIconsRow({
    super.key,
    required this.amenityIds,
    this.showLabels = false,
  });

  final List<String> amenityIds;
  final bool showLabels;

  @override
  Widget build(BuildContext context) {
    final amenities = resolveBuildingAmenities(amenityIds);
    if (amenities.isEmpty) {
      return const SizedBox.shrink();
    }

    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final amenity in amenities)
          Semantics(
            label: amenity.label,
            child: showLabels
                ? Container(
                    width: 86,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface.withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: AppColors.border),
                      boxShadow: AppShadows.sm,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          amenity.icon,
                          size: 20,
                          color: AppColors.textPrimary,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          amenity.label,
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  )
                : Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.surface.withValues(alpha: 0.88),
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.border),
                      boxShadow: AppShadows.sm,
                    ),
                    child: Icon(
                      amenity.icon,
                      size: 16,
                      color: AppColors.textPrimary,
                    ),
                  ),
              ),
      ],
    );
  }
}
