import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api/dio_provider.dart';
import '../models/staff_shift_state.dart';
import 'staff_shift_service.dart';

final staffPresenceServiceProvider = Provider<StaffPresenceService>((ref) {
  return StaffPresenceService(ref.watch(dioProvider));
});

/// Syncs local shift state to the backend for manager dispatch visibility.
class StaffPresenceService {
  StaffPresenceService(this._dio);

  final Dio _dio;

  Future<void> syncFromShift(StaffShiftRecord shift) async {
    try {
      await _dio.put<Map<String, dynamic>>(
        '/staff/presence',
        data: {
          'shift_status': shift.status.value,
          'start_time': shift.startTime?.toIso8601String(),
          'break_time': shift.breakTime?.toIso8601String(),
          'end_time': shift.endTime?.toIso8601String(),
          'last_active_at': shift.lastActiveAt?.toIso8601String(),
        },
      );
    } on DioException {
      // Online-only dispatch; ignore when offline.
    }
  }
}
