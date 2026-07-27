import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/cache/operational_cache.dart';
import '../../../core/cache/operational_fetch.dart';
import '../../../core/debug/trace_401.dart';
import '../../../core/debug/auth_debug.dart';
import '../../auth/providers/auth_provider.dart';
import '../../../services/api/dio_provider.dart';
import '../services/notifications_service.dart';

final notificationsListProvider =
    FutureProvider.autoDispose<List<AppNotification>>((ref) async {
      final auth = ref.watch(authProvider);
      if (!auth.isAuthenticated) return const [];
      final dio = ref.watch(dioProvider);
      try {
        return await fetchOperationalList(
          ref: ref,
          cacheKey: OperationalCacheKeys.notifications,
          fetchMaps: () async {
            final response = await dio.get<Map<String, dynamic>>(
              '/notifications',
            );
            final data = response.data?['data'];
            if (data is! List) return [];
            return data.cast<Map<String, dynamic>>();
          },
          parse: AppNotification.fromJson,
        );
      } on DioException catch (error, stackTrace) {
        logDioException(error, stackTrace);
        log401Trace('notificationsListProvider', error, stackTrace: stackTrace);
        rethrow;
      }
    });

final unreadNotificationsCountProvider = FutureProvider<int>((ref) async {
  final auth = ref.watch(authProvider);
  if (!auth.isAuthenticated) return 0;
  try {
    return await ref.read(notificationsServiceProvider).unreadCount();
  } on DioException catch (error, stackTrace) {
    logDioException(error, stackTrace);
    log401Trace(
      'unreadNotificationsCountProvider',
      error,
      stackTrace: stackTrace,
    );
    rethrow;
  }
});
