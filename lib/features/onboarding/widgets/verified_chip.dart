import 'package:flutter/cupertino.dart';
import 'package:building_management_app/design_system/design_tokens.dart';

/// Compact verified chip used in headers after approval.
class VerifiedChip extends StatelessWidget {
  final String role;
  final DateTime? verifiedAt;
  const VerifiedChip({Key? key, required this.role, this.verifiedAt})
    : super(key: key);

  @override
  Widget build(BuildContext context) {
    final text = 'Verified ${_roleLabel(role)}';
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.small,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: AppColors.gold,
        borderRadius: BorderRadius.circular(999),
        boxShadow: [AppShadows.card],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            CupertinoIcons.check_mark,
            size: 14,
            color: CupertinoColors.white,
          ),
          const SizedBox(width: AppSpacing.xsmall),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                text,
                style: AppTypography.micro.copyWith(
                  color: CupertinoColors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (verifiedAt != null)
                Text(
                  _formattedDate(verifiedAt!),
                  style: AppTypography.micro.copyWith(
                    color: CupertinoColors.white.withOpacity(0.85),
                    fontWeight: FontWeight.w400,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  String _roleLabel(String r) {
    final lower = r.toLowerCase();
    if (lower.contains('owner')) return 'Owner';
    if (lower.contains('tenant')) return 'Tenant';
    return 'Resident';
  }

  String _formattedDate(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }
}
