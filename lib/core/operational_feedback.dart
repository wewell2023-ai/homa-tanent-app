import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum OperationalFeedbackTone { success, neutral, destructive }

final operationalFeedbackProvider =
    NotifierProvider<OperationalFeedbackNotifier, OperationalFeedbackState?>(
  OperationalFeedbackNotifier.new,
);

class OperationalFeedbackState {
  const OperationalFeedbackState({
    required this.message,
    this.tone = OperationalFeedbackTone.success,
  });

  final String message;
  final OperationalFeedbackTone tone;
}

class OperationalFeedbackNotifier extends Notifier<OperationalFeedbackState?> {
  @override
  OperationalFeedbackState? build() => null;

  void show(
    String message, {
    OperationalFeedbackTone tone = OperationalFeedbackTone.success,
    bool haptic = true,
  }) {
    if (haptic) {
      switch (tone) {
        case OperationalFeedbackTone.success:
          HapticFeedback.lightImpact();
        case OperationalFeedbackTone.destructive:
          HapticFeedback.mediumImpact();
        case OperationalFeedbackTone.neutral:
          HapticFeedback.selectionClick();
      }
    }
    state = OperationalFeedbackState(message: message, tone: tone);
  }

  void clear() => state = null;
}

abstract final class OperationalFeedback {
  static void success(WidgetRef ref, String message) {
    ref.read(operationalFeedbackProvider.notifier).show(message);
  }

  static void neutral(WidgetRef ref, String message) {
    ref
        .read(operationalFeedbackProvider.notifier)
        .show(message, tone: OperationalFeedbackTone.neutral);
  }

  static void destructive(WidgetRef ref, String message) {
    ref.read(operationalFeedbackProvider.notifier).show(
          message,
          tone: OperationalFeedbackTone.destructive,
        );
  }
}
