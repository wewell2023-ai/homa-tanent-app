import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api/dio_provider.dart';
import '../models/parking_assignment.dart';

final parkingAssignmentServiceProvider =
    Provider<ParkingAssignmentService>((ref) {
  return ParkingAssignmentService(ref.watch(dioProvider));
});

class ParkingAssignmentService {
  ParkingAssignmentService(this._dio);

  final Dio _dio;

  Future<List<ParkingAssignment>> listMyStalls() async {
    final response = await _dio.get<Map<String, dynamic>>('/parking/my-stalls');
    final data = response.data?['data'];
    if (data is List) {
      return data
          .cast<Map<String, dynamic>>()
          .map(ParkingAssignment.fromJson)
          .toList();
    }
    return const [];
  }
}
