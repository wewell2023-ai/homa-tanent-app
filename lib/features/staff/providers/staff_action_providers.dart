import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/operational_feedback.dart';
import '../../../services/api/dio_provider.dart';
import '../analytics/staff_analytics.dart';
import '../models/staff_task.dart';
import '../offline/pending_action_models.dart';
import '../services/staff_performance_service.dart';
import '../services/staff_photo_service.dart';
import '../services/staff_shift_service.dart';
import '../services/staff_task_actions_service.dart';
import '../utils/staff_task_action_rules.dart';
import 'staff_providers.dart';

final staffTaskActionControllerProvider = AutoDisposeAsyncNotifierProviderFamily<
    StaffTaskActionController,
    StaffTask?,
    ({StaffTaskKind kind, String id})>(StaffTaskActionController.new);

class StaffTaskActionController
    extends AutoDisposeFamilyAsyncNotifier<StaffTask?, ({StaffTaskKind kind, String id})> {
  @override
  Future<StaffTask?> build(arg) async {
    return ref.read(staffTaskDetailProvider(arg).future);
  }

  Future<void> apply(StaffTaskAction action) async {
    final current = state.valueOrNull;
    if (current == null) return;

    state = const AsyncLoading<StaffTask?>().copyWithPrevious(state);
    try {
      final updated =
          await ref.read(staffTaskActionsServiceProvider).applyAction(current, action);
      state = AsyncData(updated);
      ref.invalidate(staffTasksBundleProvider);
      ref.invalidate(staffDashboardProvider);
      ref.read(staffShiftProvider.notifier).touchActive();
      ref.read(operationalFeedbackProvider.notifier).show(_successMessage(action));
      if (_isCompletion(action)) {
        StaffAnalytics.taskCompleted(
          taskType: current.kind.value,
          taskId: current.id,
          wasOverdue: current.isOverdue,
        );
        await ref.read(staffPerformanceServiceProvider).recordTaskCompleted(
              kind: current.kind,
              taskId: current.id,
              wasOverdue: current.isOverdue,
            );
      }
    } on DioException catch (error, stack) {
      state = AsyncError<StaffTask?>(error, stack).copyWithPrevious(state);
      ref.read(operationalFeedbackProvider.notifier).show(
            mapDioException(error).message,
            tone: OperationalFeedbackTone.destructive,
          );
      await _enqueuePending(current, action);
    } catch (error, stack) {
      state = AsyncError<StaffTask?>(error, stack).copyWithPrevious(state);
      ref.read(operationalFeedbackProvider.notifier).show(
            error.toString(),
            tone: OperationalFeedbackTone.destructive,
          );
    }
  }

  bool _isCompletion(StaffTaskAction action) {
    final status = action.payload['status'];
    final result = action.payload['result'];
    return status == 'completed' ||
        status == 'resolved' ||
        result != null;
  }

  String _successMessage(StaffTaskAction action) {
    return switch (action.id) {
      'complete' || 'resolved' || 'complete_pass' || 'complete_compliant' =>
        'Task updated successfully.',
      _ => 'Status updated.',
    };
  }

  Future<void> _enqueuePending(StaffTask task, StaffTaskAction action) async {
    final type = action.payload.containsKey('result')
        ? PendingStaffActionType.inspectionResult
        : PendingStaffActionType.statusUpdate;
    await ref.read(pendingStaffActionQueueProvider).enqueue(
          PendingStaffAction(
            id: '${task.kind.value}-${task.id}-${action.id}',
            actionType: type,
            entityType: task.kind.value,
            entityId: task.id,
            payload: action.payload,
            createdAt: DateTime.now(),
          ),
        );
  }
}
