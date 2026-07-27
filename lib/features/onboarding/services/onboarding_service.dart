import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api/dio_provider.dart';
import '../utils/join_slug_parser.dart';

final onboardingServiceProvider = Provider<OnboardingService>((ref) {
  return OnboardingService(ref.watch(dioProvider));
});

class BuildingJoinPreview {
  const BuildingJoinPreview({
    required this.buildingId,
    required this.name,
    this.city,
    this.logoUrl,
    this.publicJoinEnabled = true,
  });

  final String buildingId;
  final String name;
  final String? city;
  final String? logoUrl;
  final bool publicJoinEnabled;

  factory BuildingJoinPreview.fromJson(Map<String, dynamic> json) {
    return BuildingJoinPreview(
      buildingId: json['building_id']?.toString() ?? '',
      name: json['name'] as String? ?? 'Building',
      city: json['city'] as String?,
      logoUrl: json['logo_url'] as String?,
      publicJoinEnabled: json['public_join_enabled'] as bool? ?? true,
    );
  }
}

class OnboardingService {
  OnboardingService(this._dio);

  final Dio _dio;

  String _normalizeSlug(String input) {
    final slug = parseJoinSlug(input);
    if (slug == null || slug.isEmpty) {
      throw FormatException(
        'Enter a valid invite code or scan a join QR code.',
      );
    }
    return slug;
  }

  Map<String, dynamic> _unwrapData(Map<String, dynamic>? json) {
    if (json == null) {
      throw const FormatException('Empty response from server');
    }
    final data = json['data'];
    if (data is Map<String, dynamic>) return data;
    return json;
  }

  Future<BuildingJoinPreview> previewBuilding(String input) async {
    final slug = _normalizeSlug(input);
    final response = await _dio.get<Map<String, dynamic>>(
      '/buildings/join/$slug',
    );
    return BuildingJoinPreview.fromJson(_unwrapData(response.data));
  }

  Future<Map<String, dynamic>> joinBuilding(String input) async {
    final slug = _normalizeSlug(input);
    final response = await _dio.post<Map<String, dynamic>>(
      '/buildings/join/$slug',
    );
    final json = response.data;
    if (json == null) {
      throw const FormatException('Empty response from server');
    }
    final building = json['building'];
    if (building is Map<String, dynamic>) return building;
    return _unwrapData(json);
  }

  Future<List<Map<String, dynamic>>> listBuildingUnits(
    String buildingId,
  ) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/buildings/$buildingId/units',
    );
    final data = response.data?['data'];
    if (data is List) {
      return data.cast<Map<String, dynamic>>();
    }
    return const [];
  }

  Future<Map<String, dynamic>> submitUnitClaim({
    required String unitId,
    required String requestedRole,
    String? notes,
    String? relationshipType,
    String? proofType,
    bool? ownerLivesInUnit,
  }) async {
    final data = <String, dynamic>{
      'unit_id': unitId,
      'requested_role': requestedRole,
    };
    if (notes != null) {
      data['notes'] = notes;
    }
    if (relationshipType != null && relationshipType.isNotEmpty) {
      data['relationship_type'] = relationshipType;
    }
    if (proofType != null && proofType.isNotEmpty) {
      data['proof_type'] = proofType;
    }
    if (requestedRole.toLowerCase() == 'owner' && ownerLivesInUnit != null) {
      data['owner_lives_in_unit'] = ownerLivesInUnit;
    }

    final response = await _dio.post<Map<String, dynamic>>(
      '/unit-claims',
      data: data,
    );
    return _unwrapData(response.data);
  }
}
