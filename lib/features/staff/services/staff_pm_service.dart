import 'package:dio/dio.dart';

import '../models/staff_my_day.dart';
import '../models/staff_task.dart';

class StaffPmService {
  StaffPmService(this._dio);

  final Dio _dio;

  Future<List<StaffDayItem>> queue({required String bucket}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/staff/preventive-maintenance/queue',
      queryParameters: {'bucket': bucket},
    );
    final data = response.data?['data'];
    if (data is! List) return [];

    final today = DateTime.now().toIso8601String().substring(0, 10);
    return data.map((row) {
      final json = row as Map<String, dynamic>;
      final plan = json['plan'] as Map<String, dynamic>?;
      final due = json['scheduled_date'] as String?;
      final overdue = due != null && due.compareTo(today) < 0;
      return StaffDayItem(
        kind: StaffTaskKind.pm,
        id: '${json['id']}',
        title: plan?['name'] as String? ?? 'Preventive maintenance',
        status: json['status'] as String?,
        priority: plan?['priority'] as String?,
        dueDate: due,
        isOverdue: overdue,
      );
    }).toList();
  }
}
