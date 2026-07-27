import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api/dio_provider.dart';
import '../models/staff_dashboard.dart';

final staffDashboardServiceProvider = Provider<StaffDashboardService>((ref) {
  return StaffDashboardService(ref.watch(dioProvider));
});

class StaffDashboardService {
  StaffDashboardService(this._dio);

  final Dio _dio;

  Future<Map<String, dynamic>> fetchRaw() async {
    final response = await _dio.get<Map<String, dynamic>>('/dashboard/staff');
    final data = response.data?['data'] as Map<String, dynamic>?;
    if (data == null) {
      throw const FormatException('Invalid staff dashboard response');
    }
    return data;
  }

  Future<StaffDashboard> fetch() async {
    return StaffDashboard.fromJson(await fetchRaw());
  }
}
