import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/operational_feedback.dart';
import '../core/connectivity/connectivity_service.dart';
import '../design_system/design_system.dart';
import 'stale_data_banner.dart';

/// App-level offline banner + transient operational feedback.
class OperationalShell extends ConsumerStatefulWidget {
  const OperationalShell({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<OperationalShell> createState() => _OperationalShellState();
}

class _OperationalShellState extends ConsumerState<OperationalShell> {
  Timer? _feedbackTimer;

  @override
  void dispose() {
    _feedbackTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final online = ref.watch(connectivityOnlineProvider).value ?? true;
    final feedback = ref.watch(operationalFeedbackProvider);

    ref.listen<OperationalFeedbackState?>(operationalFeedbackProvider, (prev, next) {
      _feedbackTimer?.cancel();
      if (next != null) {
        _feedbackTimer = Timer(const Duration(seconds: 3), () {
          ref.read(operationalFeedbackProvider.notifier).clear();
        });
      }
    });

    return Column(
      children: [
        if (!online)
          const StaleDataBanner(
            message: 'You appear to be offline. Some data may be outdated.',
          ),
        if (feedback != null) _FeedbackBanner(state: feedback),
        Expanded(child: widget.child),
      ],
    );
  }
}

class _FeedbackBanner extends StatelessWidget {
  const _FeedbackBanner({required this.state});

  final OperationalFeedbackState state;

  @override
  Widget build(BuildContext context) {
    final tone = switch (state.tone) {
      OperationalFeedbackTone.success => StatusTone.success,
      OperationalFeedbackTone.destructive => StatusTone.error,
      OperationalFeedbackTone.neutral => StatusTone.info,
    };
    final colors = StatusColors.forTone(tone);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      color: colors.background,
      child: Text(
        state.message,
        textAlign: TextAlign.center,
        style: AppTypography.bodySm.copyWith(color: colors.foreground),
      ),
    );
  }
}
