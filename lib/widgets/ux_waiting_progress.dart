import 'package:flutter/cupertino.dart';

import '../core/theme.dart';
import '../design_system/design_system.dart';

/// Human-friendly waiting state with progress steps — no backend jargon.
class UxWaitingProgress extends StatelessWidget {
  const UxWaitingProgress({
    super.key,
    required this.title,
    required this.summary,
    required this.whoActs,
    required this.whatNext,
    this.estimatedTime = 'Usually within 1–2 business days',
    required this.steps,
    required this.currentStepIndex,
    this.statusLabel,
  });

  final String title;
  final String summary;
  final String whoActs;
  final String whatNext;
  final String estimatedTime;
  final List<String> steps;
  final int currentStepIndex;
  final String? statusLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: AppTypography.sectionTitle),
        const SizedBox(height: AppSpacing.sm),
        Text(
          summary,
          style: AppTypography.secondary.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.lg),
        _ProgressSteps(steps: steps, currentIndex: currentStepIndex),
        const SizedBox(height: AppSpacing.lg),
        _InfoBlock(label: 'Who needs to act', value: whoActs),
        const SizedBox(height: AppSpacing.sm),
        _InfoBlock(label: 'What happens next', value: whatNext),
        const SizedBox(height: AppSpacing.sm),
        _InfoBlock(label: 'Estimated time', value: estimatedTime),
        if (statusLabel != null) ...[
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              statusLabel!,
              style: AppTypography.caption.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _ProgressSteps extends StatelessWidget {
  const _ProgressSteps({required this.steps, required this.currentIndex});

  final List<String> steps;
  final int currentIndex;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _StepDot(done: i < currentIndex, active: i == currentIndex),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    steps[i],
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: i == currentIndex
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color: i <= currentIndex
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (i < steps.length - 1)
            Padding(
              padding: const EdgeInsets.only(left: 7, top: 4, bottom: 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(width: 2, height: 16, color: AppColors.border),
              ),
            ),
        ],
      ],
    );
  }
}

class _StepDot extends StatelessWidget {
  const _StepDot({required this.done, required this.active});

  final bool done;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = done
        ? AppColors.primary
        : active
        ? AppColors.primary
        : AppColors.border;
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? AppColors.primary : CupertinoColors.white,
        border: Border.all(color: color, width: 2),
      ),
      child: done
          ? const Icon(CupertinoIcons.checkmark, size: 10, color: CupertinoColors.white)
          : null,
    );
  }
}

class _InfoBlock extends StatelessWidget {
  const _InfoBlock({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
      ],
    );
  }
}
