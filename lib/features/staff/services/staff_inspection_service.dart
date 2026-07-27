import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api/dio_provider.dart';
import '../models/staff_task.dart';

/// Focused inspection API wrapper (assigned queue only).
final staffInspectionServiceProvider = Provider<StaffInspectionService>((ref) {
  return StaffInspectionService(ref.watch(dioProvider));
});

class StaffInspectionService {
  StaffInspectionService(this._dio);

  final Dio _dio;

  Future<List<StaffTask>> assignedQueue() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/inspections/my-queue',
      queryParameters: {'filter': 'assigned'},
    );
    final data = response.data?['data'];
    if (data is! List) return [];
    return data
        .map((e) => StaffTask.fromInspection(e as Map<String, dynamic>))
        .toList();
  }

  Future<StaffTask?> show(String id) async {
    final response = await _dio.get<Map<String, dynamic>>('/inspections/$id');
    final data = response.data?['data'] as Map<String, dynamic>?;
    if (data == null) return null;
    return StaffTask.fromInspection(data);
  }
}
