import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api/dio_provider.dart';
import '../models/household_join_request.dart';

final householdJoinServiceProvider = Provider<HouseholdJoinService>((ref) {
  return HouseholdJoinService(ref.watch(dioProvider));
});

class HouseholdJoinService {
  HouseholdJoinService(this._dio);

  final Dio _dio;

  Future<HouseholdJoinRequest> submit({
    required String buildingId,
    required String unitId,
    required String requestedRole,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/household-join-requests',
      data: {
        'building_id': buildingId,
        'unit_id': unitId,
        'requested_role': requestedRole,
      },
    );
    final data = response.data?['data'];
    if (data is Map<String, dynamic>) {
      return HouseholdJoinRequest.fromJson(data);
    }
    throw const FormatException('Invalid join request response');
  }

  Future<HouseholdJoinRequest?> fetchMyActive() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/household-join-requests/my',
    );
    final data = response.data?['data'];
    if (data == null) return null;
    if (data is Map<String, dynamic>) {
      return HouseholdJoinRequest.fromJson(data);
    }
    return null;
  }

  Future<HouseholdJoinRequest> cancel(String requestId) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/household-join-requests/$requestId/cancel',
    );
    final data = response.data?['data'];
    if (data is Map<String, dynamic>) {
      return HouseholdJoinRequest.fromJson(data);
    }
    throw const FormatException('Invalid cancel response');
  }

  Future<List<HouseholdJoinRequest>> listForUnit(String unitId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/units/$unitId/household/join-requests',
    );
    final data = response.data?['data'];
    if (data is List) {
      return data
          .cast<Map<String, dynamic>>()
          .map(HouseholdJoinRequest.fromJson)
          .toList();
    }
    return const [];
  }

  Future<({HouseholdJoinRequest request, String inviteUrl, String? plainToken})>
      approve({
    required String unitId,
    required String requestId,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/units/$unitId/household/join-requests/$requestId/approve',
    );
    final data = response.data?['data'];
    final inviteUrl = response.data?['invite_url'] as String?;
    final plainToken = response.data?['plain_token'] as String?;
    if (data is Map<String, dynamic> && inviteUrl != null) {
      return (
        request: HouseholdJoinRequest.fromJson(data),
        inviteUrl: inviteUrl,
        plainToken: plainToken,
      );
    }
    throw const FormatException('Invalid approve response');
  }

  Future<HouseholdJoinRequest> reject({
    required String unitId,
    required String requestId,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/units/$unitId/household/join-requests/$requestId/reject',
    );
    final data = response.data?['data'];
    if (data is Map<String, dynamic>) {
      return HouseholdJoinRequest.fromJson(data);
    }
    throw const FormatException('Invalid reject response');
  }
}
