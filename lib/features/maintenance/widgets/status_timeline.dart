import 'package:flutter/cupertino.dart';

import '../../../core/theme.dart';

const _statusOrder = [
  'open',
  'assigned',
  'in_progress',
  'waiting_parts',
  'resolved',
  'closed',
];

const _statusLabels = {
  'open': 'Submitted',
  'assigned': 'Assigned',
  'in_progress': 'In progress',
  'waiting_parts': 'Waiting for parts',
  'resolved': 'Resolved',
  'closed': 'Closed',
  'cancelled': 'Cancelled',
};

class StatusTimeline extends StatelessWidget {
  const StatusTimeline({super.key, required this.currentStatus});

  final String currentStatus;

  @override
  Widget build(BuildContext context) {
    final currentIndex = _statusOrder.indexOf(currentStatus);
    final steps = currentStatus == 'cancelled'
        ? ['open', 'cancelled']
        : _statusOrder.where((s) => s != 'waiting_parts' || currentStatus == 'waiting_parts').take(6).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < steps.length; i++)
          _TimelineRow(
            label: _statusLabels[steps[i]] ?? steps[i],
            isComplete: currentStatus == 'cancelled'
                ? steps[i] == 'open' || steps[i] == 'cancelled'
                : _statusOrder.indexOf(steps[i]) <= currentIndex && currentIndex >= 0,
            isCurrent: steps[i] == currentStatus,
            isLast: i == steps.length - 1,
          ),
      ],
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.label,
    required this.isComplete,
    required this.isCurrent,
    required this.isLast,
  });

  final String label;
  final bool isComplete;
  final bool isCurrent;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final dotColor = isCurrent
        ? AppColors.primary
        : isComplete
            ? AppColors.success
            : AppColors.border;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isCurrent ? AppColors.primary : AppColors.border,
                      width: 2,
                    ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: isComplete ? AppColors.success : AppColors.border,
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16, left: 4),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w400,
                  color: isCurrent ? AppColors.textPrimary : AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
