import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../features/auth/providers/auth_provider.dart';
import '../../../services/api/dio_provider.dart';
import '../models/staff_dashboard.dart';
import '../models/staff_task.dart';
import 'staff_task_actions_service.dart';
import '../repositories/staff_task_repository.dart';
import 'staff_dashboard_service.dart';

final staffTaskServiceProvider = Provider<StaffTaskService>((ref) {
  return StaffTaskService(
    ref.watch(dioProvider),
    ref.watch(staffDashboardServiceProvider),
    ref.watch(staffTaskActionsServiceProvider),
    ref.watch(authProvider).resident?.user.id,
  );
});

final staffTaskRepositoryProvider = Provider<StaffTaskRepository>((ref) {
  return ref.watch(staffTaskServiceProvider);
});

class StaffTaskService implements StaffTaskRepository {
  StaffTaskService(
    this._dio,
    this._dashboardService,
    this._actionsService,
    this._userId,
  );

  final Dio _dio;
  final StaffDashboardService _dashboardService;
  final StaffTaskActionsService _actionsService;
  final String? _userId;

  @override
  Future<StaffDashboard> fetchDashboard() => _dashboardService.fetch();

  @override
  Future<List<StaffTask>> fetchWorkOrders() async {
    if (_userId == null) return [];

    final response = await _dio.get<Map<String, dynamic>>(
      '/work-orders',
      queryParameters: {'assigned_to': _userId},
    );
    return _mapList(response.data?['data'], StaffTask.fromWorkOrder);
  }

  @override
  Future<List<StaffTask>> fetchMaintenanceRequests() async {
    final response =
        await _dio.get<Map<String, dynamic>>('/staff/maintenance-requests/my');
    final data = response.data?['data'];
    if (data is List) {
      return data
          .map((e) => StaffTask.fromMaintenance(e as Map<String, dynamic>))
          .toList();
    }
    return _mapList(data, StaffTask.fromMaintenance);
  }

  @override
  Future<List<StaffTask>> fetchInspections() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/inspections/my-queue',
      queryParameters: {'filter': 'assigned'},
    );
    return _mapList(response.data?['data'], StaffTask.fromInspection);
  }

  @override
  Future<List<StaffTask>> fetchComplianceTasks() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/compliance/my-queue',
      queryParameters: {'filter': 'assigned'},
    );
    return _mapList(response.data?['data'], StaffTask.fromCompliance);
  }

  @override
  Future<StaffTask?> fetchTaskDetail({
    required StaffTaskKind kind,
    required String id,
  }) async {
    return switch (kind) {
      StaffTaskKind.workOrder => _fetchWorkOrder(id),
      StaffTaskKind.maintenance => _fetchMaintenance(id),
      StaffTaskKind.pm => _fetchPmExecution(id),
      StaffTaskKind.inspection => _fetchInspection(id),
      StaffTaskKind.compliance => _fetchCompliance(id),
    };
  }

  Future<StaffTask?> _fetchWorkOrder(String id) async {
    final response = await _dio.get<Map<String, dynamic>>('/work-orders/$id');
    final data = response.data?['data'] as Map<String, dynamic>?;
    if (data == null) return null;
    return StaffTask.fromWorkOrder(data);
  }

  Future<StaffTask?> _fetchMaintenance(String id) async {
    final response =
        await _dio.get<Map<String, dynamic>>('/maintenance-requests/$id');
    final data = response.data?['data'] as Map<String, dynamic>?;
    if (data == null) return null;
    return StaffTask.fromMaintenance(data);
  }

  Future<StaffTask?> _fetchPmExecution(String id) async {
    final response =
        await _dio.get<Map<String, dynamic>>('/maintenance-executions/$id');
    final data = response.data?['data'] as Map<String, dynamic>?;
    if (data == null) return null;
    return StaffTask.fromPmExecution(data);
  }

  Future<StaffTask?> _fetchInspection(String id) async {
    final response = await _dio.get<Map<String, dynamic>>('/inspections/$id');
    final data = response.data?['data'] as Map<String, dynamic>?;
    if (data == null) return null;
    final task = StaffTask.fromInspection(data);
    final history = await _actionsService.fetchHistoryFor(task);
    return task.copyWith(history: history);
  }

  Future<StaffTask?> _fetchCompliance(String id) async {
    final response = await _dio.get<Map<String, dynamic>>('/compliance/$id');
    final data = response.data?['data'] as Map<String, dynamic>?;
    if (data == null) return null;
    final task = StaffTask.fromCompliance(data);
    final history = await _actionsService.fetchHistoryFor(task);
    return task.copyWith(history: history);
  }

  List<StaffTask> _mapList(
    dynamic data,
    StaffTask Function(Map<String, dynamic>) mapper,
  ) {
    if (data is! List) return [];
    return data.map((e) => mapper(e as Map<String, dynamic>)).toList();
  }
}
