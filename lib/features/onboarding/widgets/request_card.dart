import 'package:flutter/cupertino.dart';
import 'package:building_management_app/design_system/design_tokens.dart';
import 'status_badge.dart';

class RequestCard extends StatelessWidget {
  final String unitNumber;
  final String role;
  final String status;
  final DateTime? submittedAt;
  final VoidCallback? onView;

  const RequestCard({
    Key? key,
    required this.unitNumber,
    required this.role,
    required this.status,
    this.submittedAt,
    this.onView,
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
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(unitNumber, style: AppTypography.h3),
                const SizedBox(height: AppSpacing.xsmall),
                Text(
                  role,
                  style: AppTypography.small.copyWith(color: AppColors.blue500),
                ),
                const SizedBox(height: AppSpacing.xsmall),
                if (submittedAt != null)
                  Text(
                    'Submitted ${_relative(submittedAt!)}',
                    style: AppTypography.micro.copyWith(
                      color: AppColors.charcoal.withOpacity(0.7),
                    ),
                  ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              StatusBadge(status: status),
              const SizedBox(height: AppSpacing.small),
              CupertinoButton.filled(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                onPressed: onView,
                child: const Text('View'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _relative(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inDays >= 1) return '${diff.inDays}d ago';
    if (diff.inHours >= 1) return '${diff.inHours}h ago';
    if (diff.inMinutes >= 1) return '${diff.inMinutes}m ago';
    return 'just now';
  }
}
