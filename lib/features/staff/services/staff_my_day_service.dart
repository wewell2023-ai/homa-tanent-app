import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api/dio_provider.dart';
import '../models/staff_my_day.dart';
import 'staff_dashboard_service.dart';

final staffMyDayServiceProvider = Provider<StaffMyDayService>((ref) {
  return StaffMyDayService(
    ref.watch(dioProvider),
    ref.watch(staffDashboardServiceProvider),
  );
});

final staffMyDayProvider = FutureProvider.autoDispose<StaffMyDay>((ref) {
  return ref.watch(staffMyDayServiceProvider).fetch();
});

class StaffMyDayService {
  StaffMyDayService(this._dio, this._dashboardService);

  final Dio _dio;
  final StaffDashboardService _dashboardService;

  Future<StaffMyDay> fetch() async {
    final dashboard = await _dashboardService.fetchRaw();
    List<Map<String, dynamic>> compliance = const [];
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/compliance/my-queue',
        queryParameters: {'filter': 'assigned'},
      );
      final data = response.data?['data'];
      if (data is List) {
        compliance = data.cast<Map<String, dynamic>>();
      }
    } catch (_) {
      // Compliance queue optional when capability missing.
    }

    return StaffMyDay.fromQueues(
      dashboard: dashboard,
      complianceAssigned: compliance,
    );
  }
}
