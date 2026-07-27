import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api/dio_provider.dart';
import '../models/unit_claim_request.dart';

final unitClaimServiceProvider = Provider<UnitClaimService>((ref) {
  return UnitClaimService(ref.watch(dioProvider));
});

class UnitClaimService {
  UnitClaimService(this._dio);

  final Dio _dio;

  Future<UnitClaimRequest> submit({
    required String unitId,
    required String requestedRole,
    String? notes,
    String? relationshipType,
    String? proofType,
    bool? ownerLivesInUnit,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/unit-claims',
      data: {
        'unit_id': unitId,
        'requested_role': requestedRole,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
        if (relationshipType != null && relationshipType.isNotEmpty)
          'relationship_type': relationshipType,
        if (proofType != null && proofType.isNotEmpty) 'proof_type': proofType,
        if (requestedRole.toLowerCase() == 'owner' && ownerLivesInUnit != null)
          'owner_lives_in_unit': ownerLivesInUnit,
      },
    );
    final data = response.data?['data'];
    if (data is Map<String, dynamic>) {
      return UnitClaimRequest.fromJson(data);
    }
    throw const FormatException('Invalid unit claim response');
  }

  Future<List<UnitClaimRequest>> pending({String? buildingId}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/unit-claims/pending',
      queryParameters: {
        if (buildingId != null && buildingId.isNotEmpty)
          'building_id': buildingId,
      },
    );
    final data = response.data?['data'];
    if (data is List) {
      return data
          .whereType<Map<String, dynamic>>()
          .map(UnitClaimRequest.fromJson)
          .toList();
    }
    return const [];
  }

  Future<List<UnitClaimRequest>> recent({String? buildingId}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/unit-claims/recent',
      queryParameters: {
        if (buildingId != null && buildingId.isNotEmpty)
          'building_id': buildingId,
      },
    );
    final data = response.data?['data'];
    if (data is List) {
      return data
          .whereType<Map<String, dynamic>>()
          .map(UnitClaimRequest.fromJson)
          .toList();
    }
    return const [];
  }

  Future<List<UnitClaimRequest>> my() async {
    final response = await _dio.get<Map<String, dynamic>>('/unit-claims/my');
    final data = response.data?['data'];
    if (data is List) {
      return data
          .whereType<Map<String, dynamic>>()
          .map(UnitClaimRequest.fromJson)
          .toList();
    }
    return const [];
  }

  Future<UnitClaimRequest> approve(String claimId, {String? notes}) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/unit-claims/$claimId/approve',
      data: {if (notes != null && notes.isNotEmpty) 'notes': notes},
    );
    final claim = response.data?['claim'];
    if (claim is Map<String, dynamic>) {
      return UnitClaimRequest.fromJson(claim);
    }
    throw const FormatException('Invalid approval response');
  }

  Future<UnitClaimRequest> reject(String claimId, {String? notes}) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/unit-claims/$claimId/reject',
      data: {if (notes != null && notes.isNotEmpty) 'notes': notes},
    );
    final claim = response.data?['claim'];
    if (claim is Map<String, dynamic>) {
      return UnitClaimRequest.fromJson(claim);
    }
    throw const FormatException('Invalid reject response');
  }

  Future<UnitClaimRequest> requestDocuments(
    String claimId, {
    String? notes,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/unit-claims/$claimId/request-documents',
      data: {if (notes != null && notes.isNotEmpty) 'notes': notes},
    );
    final claim = response.data?['claim'];
    if (claim is Map<String, dynamic>) {
      return UnitClaimRequest.fromJson(claim);
    }
    throw const FormatException('Invalid document request response');
  }
}
