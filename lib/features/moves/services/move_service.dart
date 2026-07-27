import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api/dio_provider.dart';
import '../models/move_models.dart';

final moveServiceProvider = Provider<MoveService>((ref) {
  return MoveService(ref.watch(dioProvider));
});

class MoveService {
  MoveService(this._dio);

  final Dio _dio;

  Future<List<ResidentMoveRequest>> listMy() async {
    final response = await _dio.get<Map<String, dynamic>>('/moves/my');
    final data = response.data?['data'] as List<dynamic>? ?? [];
    return data
        .map((e) => ResidentMoveRequest.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ResidentMoveRequest> submit({
    required String moveType,
    required String unitId,
    required String requestedDate,
    bool elevatorReservation = false,
    String? notes,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/moves',
      data: {
        'move_type': moveType,
        'unit_id': unitId,
        'requested_date': requestedDate,
        'elevator_reservation_requested': elevatorReservation,
        if (notes != null && notes.isNotEmpty) 'resident_notes': notes,
      },
    );
    final json = response.data?['data'] as Map<String, dynamic>? ?? response.data!;
    return ResidentMoveRequest.fromJson(json);
  }

  Future<ResidentMoveRequest> cancel(String id, {String? reason}) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/moves/$id/cancel',
      data: {if (reason != null) 'reason': reason},
    );
    final json = response.data?['data'] as Map<String, dynamic>? ?? response.data!;
    return ResidentMoveRequest.fromJson(json);
  }
}
