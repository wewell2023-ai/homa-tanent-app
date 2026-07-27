import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api/dio_provider.dart';
import '../models/staff_task.dart';
import '../models/staff_task_meta.dart';
import '../utils/staff_task_action_rules.dart';

final staffTaskActionsServiceProvider = Provider<StaffTaskActionsService>((ref) {
  return StaffTaskActionsService(ref.watch(dioProvider));
});

class StaffTaskActionsService {
  StaffTaskActionsService(this._dio);

  final Dio _dio;

  Future<StaffTask> applyAction(StaffTask task, StaffTaskAction action) async {
    return switch (task.kind) {
      StaffTaskKind.workOrder => _applyWorkOrder(task, action),
      StaffTaskKind.maintenance => _applyMaintenance(task, action),
      StaffTaskKind.pm => _applyPm(task, action),
      StaffTaskKind.inspection => _applyInspection(task, action),
      StaffTaskKind.compliance => _applyCompliance(task, action),
    };
  }

  Future<StaffTask> _applyWorkOrder(StaffTask task, StaffTaskAction action) async {
    final status = action.payload['status'] as String;
    final response = await _dio.post<Map<String, dynamic>>(
      '/work-orders/${task.id}/status',
      data: {'status': status},
    );
    final data = response.data?['data'] as Map<String, dynamic>? ?? task.raw;
    return StaffTask.fromWorkOrder(data);
  }

  Future<StaffTask> _applyPm(StaffTask task, StaffTaskAction action) async {
    if (action.id == 'complete') {
      final response = await _dio.post<Map<String, dynamic>>(
        '/maintenance-executions/${task.id}/complete',
        data: {'notes': action.payload['notes']},
      );
      final data = response.data?['data'] as Map<String, dynamic>? ?? task.raw;
      return StaffTask.fromPmExecution(data);
    }

    final status = action.payload['status'] as String? ?? 'in_progress';
    final response = await _dio.patch<Map<String, dynamic>>(
      '/maintenance-executions/${task.id}/status',
      data: {'status': status},
    );
    final data = response.data?['data'] as Map<String, dynamic>? ?? task.raw;
    return StaffTask.fromPmExecution(data);
  }

  Future<StaffTask> _applyMaintenance(StaffTask task, StaffTaskAction action) async {
    final status = action.payload['status'] as String;
    final response = await _dio.post<Map<String, dynamic>>(
      '/staff/maintenance-requests/${task.id}/status',
      data: {'status': status},
    );
    final body = response.data?['maintenance_request'] as Map<String, dynamic>? ??
        response.data?['data'] as Map<String, dynamic>? ??
        task.raw;
    return StaffTask.fromMaintenance(body);
  }

  Future<StaffTask> _applyInspection(StaffTask task, StaffTaskAction action) async {
    final result = action.payload['result'] as String;
    final response = await _dio.post<Map<String, dynamic>>(
      '/inspections/${task.id}/complete',
      data: {'result': result},
    );
    final data = response.data?['data'] as Map<String, dynamic>? ?? task.raw;
    final updated = StaffTask.fromInspection(data);
    final history = await _fetchHistory('/inspections/${task.id}/history');
    return updated.copyWith(history: history);
  }

  Future<StaffTask> _applyCompliance(StaffTask task, StaffTaskAction action) async {
    final result = action.payload['result'] as String;
    final response = await _dio.post<Map<String, dynamic>>(
      '/compliance/${task.id}/complete',
      data: {'result': result},
    );
    final data = response.data?['data'] as Map<String, dynamic>? ?? task.raw;
    final updated = StaffTask.fromCompliance(data);
    final history = await _fetchHistory('/compliance/${task.id}/history');
    return updated.copyWith(history: history);
  }

  Future<List<StaffTaskHistoryEntry>> fetchHistoryFor(StaffTask task) async {
    return switch (task.kind) {
      StaffTaskKind.inspection =>
        _fetchHistory('/inspections/${task.id}/history'),
      StaffTaskKind.compliance => _fetchHistory('/compliance/${task.id}/history'),
      _ => task.history,
    };
  }

  Future<List<StaffTaskHistoryEntry>> _fetchHistory(String path) async {
    try {
      final response = await _dio.get<dynamic>(path);
      final body = response.data;
      if (body is List) {
        return parseHistory(body);
      }
      if (body is Map<String, dynamic>) {
        return parseHistory(body['data']);
      }
      return const [];
    } catch (_) {
      return const [];
    }
  }
}
