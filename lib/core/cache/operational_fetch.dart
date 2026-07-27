import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/api_error.dart';
import '../../services/api/dio_provider.dart';
import '../api_resilience.dart';
import '../connectivity/connectivity_service.dart';
import 'operational_cache.dart';
import 'stale_data_provider.dart';
import '../debug/auth_debug.dart';

bool isNetworkFailure(Object error) {
  if (error is DioException) {
    return error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout;
  }
  final api = error is ApiError ? error : null;
  return api != null && api.statusCode == null;
}

String operationalErrorMessage(Object error, {bool showingStale = false}) {
  if (showingStale) {
    return 'Connection lost. Showing your last available data.';
  }
  if (error is ApiError) return error.message;
  return apiErrorFrom(error).message;
}

/// Fetches a list, persists raw JSON maps on success, falls back to cache when offline.
Future<List<T>> fetchOperationalList<T>({
  required Ref ref,
  required String cacheKey,
  required Future<List<Map<String, dynamic>>> Function() fetchMaps,
  required T Function(Map<String, dynamic>) parse,
}) async {
  final cache = ref.read(operationalCacheProvider);
  final connectivity = ref.read(connectivityServiceProvider);

  try {
    final maps = await fetchMaps();
    await cache.saveList(cacheKey, maps);
    ref.read(staleDataFlagsProvider.notifier).clear(cacheKey);
    return maps.map(parse).toList();
  } catch (error) {
    final offline = !connectivity.isOnline || isNetworkFailure(error);
    if (offline) {
      final cached = await cache.loadList(cacheKey);
      if (cached != null && cached.isNotEmpty) {
        ref.read(staleDataFlagsProvider.notifier).mark(cacheKey);
        return cached.map(parse).toList();
      }
    }
    if (error is ApiError) rethrow;
    if (error is DioException) {
      logDioException(error);
      throw mapDioException(error);
    }
    rethrow;
  }
}
