import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/debug/trace_401.dart';
import '../../../core/debug/auth_debug.dart';
import '../../../services/api/dio_provider.dart';

final buildingsServiceProvider = Provider<BuildingsService>((ref) {
  return BuildingsService(ref.watch(dioProvider));
});

/// Thin API wrapper for building membership endpoints.
class BuildingsService {
  BuildingsService(this._dio);

  final Dio _dio;

  Future<void> joinBySlug(String slug) async {
    await _dio.post<void>('/buildings/join', data: {'slug': slug});
  }

  Future<List<Map<String, dynamic>>> listBuildings() async {
    final response = await _dio.get<Map<String, dynamic>>('/buildings');
    final data = response.data?['data'];
    if (data is List) {
      return data.cast<Map<String, dynamic>>();
    }
    return const [];
  }

  Future<Map<String, dynamic>?> fetchBuildingDetails(
    String buildingId, {
    String? buildingName,
  }) async {
    if (buildingId.isEmpty &&
        (buildingName == null || buildingName.trim().isEmpty)) {
      return null;
    }

    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/buildings/$buildingId',
      );
      final root = response.data;
      if (root == null) return null;
      final data = root['data'];
      if (data is Map<String, dynamic>) {
        if (kDebugMode) {
          debugPrint(
            '[BuildingInfoFetch] /buildings/$buildingId status=${response.statusCode} keys=${data.keys.join(',')}',
          );
        }
        return data;
      }
      return root;
    } on DioException catch (error, stackTrace) {
      logDioException(error, stackTrace);
      log401Trace('fetchBuildingDetails', error, stackTrace: stackTrace);
      if (kDebugMode) {
        debugPrint(
          '[BuildingInfoFetch] /buildings/$buildingId failed status=${error.response?.statusCode}',
        );
      }
      // Fallback for APIs that only expose /buildings list.
      List<Map<String, dynamic>> buildings = const [];
      try {
        buildings = await listBuildings();
      } on DioException catch (listError, stackTrace) {
        logDioException(listError, stackTrace);
        log401Trace('listBuildings', listError, stackTrace: stackTrace);
        return null;
      }
      final byId = buildings
          .where((b) => b['id']?.toString() == buildingId)
          .firstOrNull;
      if (byId != null) return byId;

      if (buildingName != null && buildingName.trim().isNotEmpty) {
        final target = buildingName.trim().toLowerCase();
        return buildings
            .where(
              (b) =>
                  (b['name']?.toString().trim().toLowerCase() ?? '') == target,
            )
            .firstOrNull;
      }
      return null;
    }
  }
}
