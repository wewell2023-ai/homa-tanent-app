import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../../../core/cache/operational_cache.dart';
import '../../../core/cache/operational_fetch.dart';
import '../../../core/debug/trace_401.dart';
import '../../../core/debug/auth_debug.dart';
import '../../../services/api/dio_provider.dart';
import '../models/maintenance_request.dart';
import '../services/maintenance_service.dart';

final myMaintenanceRequestsProvider =
    FutureProvider.autoDispose<List<MaintenanceRequest>>((ref) async {
      final auth = ref.watch(authProvider);
      if (!auth.isAuthenticated) return const [];
      final dio = ref.watch(dioProvider);
      try {
        return await fetchOperationalList(
          ref: ref,
          cacheKey: OperationalCacheKeys.maintenance,
          fetchMaps: () async {
            final response = await dio.get<Map<String, dynamic>>(
              '/maintenance-requests/my',
            );
            final data = response.data?['data'];
            if (data is! List) return [];
            return data.cast<Map<String, dynamic>>();
          },
          parse: MaintenanceRequest.fromJson,
        );
      } on DioException catch (error, stackTrace) {
        logDioException(error, stackTrace);
        log401Trace(
          'myMaintenanceRequestsProvider',
          error,
          stackTrace: stackTrace,
        );
        rethrow;
      }
    });

final maintenanceDetailProvider = FutureProvider.autoDispose
    .family<MaintenanceRequest, String>((ref, id) async {
      return ref.watch(maintenanceServiceProvider).getById(id);
    });

final buildingMaintenanceAssetsProvider = FutureProvider.autoDispose
    .family<List<MaintenanceRequestAsset>, String>((ref, buildingId) async {
      return ref
          .watch(maintenanceServiceProvider)
          .listBuildingAssets(buildingId);
    });
