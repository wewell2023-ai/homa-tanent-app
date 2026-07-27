import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/active_building_provider.dart';
import '../../../core/debug/trace_401.dart';
import '../../../core/debug/auth_debug.dart';
import '../services/buildings_service.dart';

final activeBuildingDetailsProvider =
    FutureProvider.autoDispose<Map<String, dynamic>?>((ref) async {
      final buildingId = ref.watch(activeBuildingIdProvider);
      if (buildingId == null || buildingId.isEmpty) return null;

      final service = ref.watch(buildingsServiceProvider);
      try {
        return await service.fetchBuildingDetails(buildingId);
      } on DioException catch (error, stackTrace) {
        logDioException(error, stackTrace);
        log401Trace(
          'activeBuildingDetailsProvider',
          error,
          stackTrace: stackTrace,
        );
        rethrow;
      }
    });
