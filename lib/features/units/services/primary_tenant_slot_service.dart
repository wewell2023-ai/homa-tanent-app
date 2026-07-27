import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api/dio_provider.dart';
import '../models/primary_tenant_slot_model.dart';

final primaryTenantSlotServiceProvider = Provider<PrimaryTenantSlotService>((
  ref,
) {
  return PrimaryTenantSlotService(ref.watch(dioProvider));
});

final primaryTenantSlotProvider = FutureProvider.autoDispose
    .family<PrimaryTenantSlot, String>((ref, unitId) async {
      return ref.watch(primaryTenantSlotServiceProvider).fetchSlot(unitId);
    });

class PrimaryTenantSlotInvitationResult {
  const PrimaryTenantSlotInvitationResult({
    required this.slot,
    required this.invitation,
  });

  final PrimaryTenantSlot slot;
  final PrimaryTenantInvitation invitation;

  factory PrimaryTenantSlotInvitationResult.fromJson(
    Map<String, dynamic> json,
  ) {
    return PrimaryTenantSlotInvitationResult(
      slot: PrimaryTenantSlot.fromJson(
        json['slot'] as Map<String, dynamic>? ?? const {},
      ),
      invitation: PrimaryTenantInvitation.fromJson(
        json['invitation'] as Map<String, dynamic>? ?? const {},
      ),
    );
  }
}

class PrimaryTenantSlotService {
  PrimaryTenantSlotService(this._dio);

  final Dio _dio;

  Future<PrimaryTenantSlot> fetchSlot(String unitId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/units/$unitId/primary-tenant-slot',
    );
    final data = response.data?['data'];
    if (data is Map<String, dynamic>) {
      return PrimaryTenantSlot.fromJson(data);
    }
    throw const FormatException('Invalid primary tenant slot response');
  }

  Future<PrimaryTenantSlot> updateSlot({
    required String unitId,
    required Map<String, dynamic> data,
  }) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/units/$unitId/primary-tenant-slot',
      data: data,
    );
    final payload = response.data?['data'];
    if (payload is Map<String, dynamic>) {
      return PrimaryTenantSlot.fromJson(payload);
    }
    throw const FormatException('Invalid primary tenant slot update response');
  }

  Future<PrimaryTenantSlotInvitationResult> generateInvitation({
    required String unitId,
    int? expiresInDays,
    String? deliveryChannel,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      final data = <String, dynamic>{};
      if (expiresInDays != null) {
        data['expires_in_days'] = expiresInDays;
      }
      if (deliveryChannel != null) {
        data['delivery_channel'] = deliveryChannel;
      }
      if (metadata != null) {
        data['metadata'] = metadata;
      }

      final response = await _dio.post<Map<String, dynamic>>(
        '/units/$unitId/primary-tenant-slot/invitations',
        data: data,
      );
      final payload = response.data?['data'];
      if (payload is Map<String, dynamic>) {
        return PrimaryTenantSlotInvitationResult.fromJson(payload);
      }
      throw const FormatException('Invalid primary tenant invitation response');
    } on DioException catch (error) {
      throw mapDioException(error);
    }
  }

  Future<PrimaryTenantSlotInvitationResult> resendInvitation(
    String unitId,
  ) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/units/$unitId/primary-tenant-slot/invitations/resend',
    );
    final payload = response.data?['data'];
    if (payload is Map<String, dynamic>) {
      return PrimaryTenantSlotInvitationResult.fromJson(payload);
    }
    throw const FormatException('Invalid primary tenant invitation response');
  }

  Future<PrimaryTenantSlot> cancelInvitation(String unitId) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/units/$unitId/primary-tenant-slot/invitations/cancel',
    );
    final payload = response.data?['data'];
    if (payload is Map<String, dynamic>) {
      return PrimaryTenantSlot.fromJson(payload);
    }
    throw const FormatException('Invalid primary tenant slot cancel response');
  }
}
