import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:building_management_app/design_system/design_tokens.dart';

class UnitCard extends StatelessWidget {
  final String unitNumber;
  final String floor;
  final String occupancy;
  final VoidCallback onClaim;

  const UnitCard({
    Key? key,
    required this.unitNumber,
    required this.floor,
    required this.occupancy,
    required this.onClaim,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: CupertinoColors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: [AppShadows.card],
      ),
      padding: const EdgeInsets.all(AppSpacing.medium),
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: AppColors.neutral300,
            child: Text(
              unitNumber.split(' ').last,
              style: AppTypography.h3.copyWith(fontSize: 16),
            ),
          ),
          const SizedBox(width: AppSpacing.medium),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(unitNumber, style: AppTypography.h3),
                const SizedBox(height: AppSpacing.xsmall),
                Text(
                  'Floor $floor · $occupancy',
                  style: AppTypography.small.copyWith(color: AppColors.blue500),
                ),
              ],
            ),
          ),
          CupertinoButton(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
            color: AppColors.gold,
            borderRadius: BorderRadius.circular(AppRadius.button),
            onPressed: onClaim,
            child: const Text(
              'Claim',
              style: TextStyle(color: CupertinoColors.white),
            ),
          ),
        ],
      ),
    );
  }
}
