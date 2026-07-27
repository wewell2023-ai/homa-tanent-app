import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../analytics/staff_analytics.dart';
import '../models/staff_performance_metrics.dart';
import '../models/staff_task.dart';
import '../offline/staff_field_storage.dart';

final staffPerformanceServiceProvider = Provider<StaffPerformanceService>((ref) {
  return StaffPerformanceService(ref.watch(staffFieldStorageProvider));
});

final staffPerformanceMetricsProvider =
    FutureProvider<StaffPerformanceMetrics>((ref) async {
  return ref.watch(staffPerformanceServiceProvider).load();
});

class StaffPerformanceService {
  StaffPerformanceService(this._storage);

  final StaffFieldStorage _storage;

  Future<StaffPerformanceMetrics> load() => _storage.readPerformance();

  Future<void> recordTaskCompleted({
    required StaffTaskKind kind,
    required String taskId,
    required bool wasOverdue,
    int? durationMinutes,
  }) async {
    final current = await load();
    var completedTasks = current.completedTasks + 1;
    var completedInspections = current.completedInspections;
    if (kind == StaffTaskKind.inspection) {
      completedInspections += 1;
    }

    var avg = current.averageCompletionMinutes;
    if (durationMinutes != null && durationMinutes > 0) {
      final total = current.completedTasks + 1;
      avg = ((avg * current.completedTasks) + durationMinutes) / total;
    }

    final next = current.copyWith(
      completedTasks: completedTasks,
      completedInspections: completedInspections,
      averageCompletionMinutes: avg,
      overdueCompletionCount: wasOverdue
          ? current.overdueCompletionCount + 1
          : current.overdueCompletionCount,
    );
    await _storage.writePerformance(next);
    StaffAnalytics.performanceSnapshot(next);
  }

  Future<void> addShiftHours(double hours) async {
    if (hours <= 0) return;
    final current = await load();
    final next = current.copyWith(shiftHours: current.shiftHours + hours);
    await _storage.writePerformance(next);
    StaffAnalytics.performanceSnapshot(next);
  }
}
