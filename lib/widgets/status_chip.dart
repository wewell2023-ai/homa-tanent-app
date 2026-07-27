import 'package:flutter/cupertino.dart';

import '../design_system/design_system.dart';

class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.status,
    this.tone,
  });

  final String status;
  final StatusTone? tone;

  @override
  Widget build(BuildContext context) {
    final resolved = StatusColors.forTone(
      tone ?? StatusColors.toneForStatus(status),
    );
    final label = StatusColors.formatStatusLabel(status);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: resolved.background,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: resolved.border),
      ),
      child: Text(
        label,
        style: AppTypography.caption.copyWith(
          color: resolved.foreground,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
