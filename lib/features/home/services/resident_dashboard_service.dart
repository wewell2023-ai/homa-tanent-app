import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api/dio_provider.dart';
import '../models/resident_dashboard.dart';

final residentDashboardServiceProvider =
    Provider<ResidentDashboardService>((ref) {
  return ResidentDashboardService(ref.watch(dioProvider));
});

class ResidentDashboardService {
  ResidentDashboardService(this._dio);

  final Dio _dio;

  Future<ResidentDashboard> fetch() async {
    final response = await _dio.get<Map<String, dynamic>>('/dashboard/resident');
    final data = response.data?['data'];
    if (data is Map<String, dynamic>) {
      return ResidentDashboard.fromJson(data);
    }
    throw const FormatException('Invalid resident dashboard response');
  }
}
