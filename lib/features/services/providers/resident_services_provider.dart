import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/active_building_provider.dart';
import '../../../core/debug/trace_401.dart';
import '../../../core/debug/auth_debug.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/resident_services_catalog.dart';
import '../services/resident_services_service.dart';

final residentServicesProvider =
    FutureProvider.autoDispose<ResidentServicesCatalog>((ref) async {
      final auth = ref.watch(authProvider);
      final buildingId = ref.watch(activeBuildingIdProvider);
      if (!auth.isAuthenticated || buildingId == null || buildingId.isEmpty) {
        return const ResidentServicesCatalog(
          buildingId: '',
          building: [],
          unit: [],
        );
      }
      try {
        return await ref.watch(residentServicesServiceProvider).fetch();
      } on DioException catch (error, stackTrace) {
        logDioException(error, stackTrace);
        log401Trace('residentServicesProvider', error, stackTrace: stackTrace);
        rethrow;
      }
    });
