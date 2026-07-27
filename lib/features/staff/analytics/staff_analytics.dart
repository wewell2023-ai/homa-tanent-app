import '../models/staff_performance_metrics.dart';

/// Lightweight hooks for staff mobile analytics (events only in S9.3).
class StaffAnalytics {
  StaffAnalytics._();

  static void taskOpened({
    required String taskType,
    required String taskId,
  }) {
    _emit('task_opened', {'task_type': taskType, 'task_id': taskId});
  }

  static void taskCompleted({
    required String taskType,
    required String taskId,
    bool wasOverdue = false,
    int? durationMinutes,
  }) {
    _emit('task_completed', {
      'task_type': taskType,
      'task_id': taskId,
      'was_overdue': wasOverdue,
      if (durationMinutes != null) 'duration_minutes': durationMinutes,
    });
  }

  static void inspectionOpened(String inspectionId) {
    taskOpened(taskType: 'inspection', taskId: inspectionId);
  }

  static void messageOpened(String conversationId) {
    _emit('message_opened', {'conversation_id': conversationId});
  }

  static void buildingOsOpened() {
    _emit('building_os_opened', const {});
  }

  static void photoCaptured({
    required String taskType,
    required String taskId,
    required String phase,
  }) {
    _emit('photo_captured', {
      'task_type': taskType,
      'task_id': taskId,
      'phase': phase,
    });
  }

  static void photoUploaded({
    required String taskType,
    required String taskId,
    required String phase,
  }) {
    _emit('photo_uploaded', {
      'task_type': taskType,
      'task_id': taskId,
      'phase': phase,
    });
  }

  static void noteAdded({
    required String taskType,
    required String taskId,
    required String noteType,
  }) {
    _emit('note_added', {
      'task_type': taskType,
      'task_id': taskId,
      'note_type': noteType,
    });
  }

  static void myDayOpened() {
    _emit('my_day_opened', const {});
  }

  static void shiftStarted() => _emit('shift_started', const {});

  static void shiftBreakStarted() => _emit('shift_break_started', const {});

  static void shiftResumed() => _emit('shift_resumed', const {});

  static void shiftEnded({required double hours}) {
    _emit('shift_ended', {'shift_hours': hours});
  }

  static void quickActionUsed(String actionId) {
    _emit('quick_action_used', {'action_id': actionId});
  }

  static void performanceSnapshot(StaffPerformanceMetrics metrics) {
    _emit('staff_performance_snapshot', metrics.toJson());
  }

  static void _emit(String name, Map<String, dynamic> props) {
    // TODO(S10+): Forward to analytics pipeline.
    assert(name.isNotEmpty);
  }
}
