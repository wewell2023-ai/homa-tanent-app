import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/active_building_provider.dart';
import '../../../core/debug/trace_401.dart';
import '../../../core/debug/auth_debug.dart';
import '../../auth/providers/auth_provider.dart';
import '../../../services/api/dio_provider.dart';
import '../models/guest_suite.dart';

final guestSuiteServiceProvider = Provider<GuestSuiteService>((ref) {
  return GuestSuiteService(ref.watch(dioProvider));
});

final guestSuitesProvider = FutureProvider.autoDispose<List<GuestSuite>>((
  ref,
) async {
  final buildingId = ref.watch(activeBuildingIdProvider);
  if (buildingId == null || buildingId.isEmpty) return const [];
  return ref.watch(guestSuiteServiceProvider).listSuites(buildingId);
});

final guestSuitePolicyProvider = FutureProvider.autoDispose<GuestSuitePolicy>((
  ref,
) async {
  final buildingId = ref.watch(activeBuildingIdProvider);
  if (buildingId == null || buildingId.isEmpty) {
    throw StateError('No active building selected.');
  }
  return ref.watch(guestSuiteServiceProvider).getPolicy(buildingId);
});

final guestSuiteReservationsProvider =
    FutureProvider.autoDispose<List<GuestSuiteReservation>>((ref) {
      final auth = ref.watch(authProvider);
      if (!auth.isAuthenticated) return Future.value(const []);
      return Future(() async {
        try {
          return await ref
              .watch(guestSuiteServiceProvider)
              .listMyReservations();
        } on DioException catch (error, stackTrace) {
          logDioException(error, stackTrace);
          log401Trace('guestSuiteService.listMyReservations', error, stackTrace: stackTrace);
          rethrow;
        }
      });
    });

final guestSuiteProvider = FutureProvider.autoDispose
    .family<GuestSuite, String>((ref, suiteId) async {
      final buildingId = ref.watch(activeBuildingIdProvider);
      if (buildingId == null || buildingId.isEmpty) {
        throw StateError('No active building selected.');
      }
      return ref.watch(guestSuiteServiceProvider).getSuite(buildingId, suiteId);
    });

final guestSuiteCalendarProvider = FutureProvider.autoDispose
    .family<GuestSuiteCalendarMonth, GuestSuiteCalendarRequest>((
      ref,
      request,
    ) async {
      final buildingId = ref.watch(activeBuildingIdProvider);
      if (buildingId == null || buildingId.isEmpty) {
        throw StateError('No active building selected.');
      }
      return ref
          .watch(guestSuiteServiceProvider)
          .getCalendar(buildingId, request.suiteId, request.month);
    });

class GuestSuiteCalendarRequest {
  const GuestSuiteCalendarRequest({required this.suiteId, required this.month});

  final String suiteId;
  final String month;

  @override
  bool operator ==(Object other) {
    return other is GuestSuiteCalendarRequest &&
        other.suiteId == suiteId &&
        other.month == month;
  }

  @override
  int get hashCode => Object.hash(suiteId, month);
}

class GuestSuiteService {
  GuestSuiteService(this._dio);

  final Dio _dio;

  Future<List<GuestSuite>> listSuites(String buildingId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/buildings/$buildingId/guest-suites',
      queryParameters: {'per_page': 100},
    );
    final data = response.data?['data'] as List<dynamic>? ?? const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(GuestSuite.fromJson)
        .toList();
  }

  Future<GuestSuite> getSuite(String buildingId, String suiteId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/buildings/$buildingId/guest-suites/$suiteId',
    );
    final data =
        response.data?['data'] as Map<String, dynamic>? ?? response.data!;
    return GuestSuite.fromJson(data);
  }

  Future<GuestSuitePolicy> getPolicy(String buildingId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/buildings/$buildingId/guest-suite-policy',
    );
    final data =
        response.data?['data'] as Map<String, dynamic>? ?? response.data!;
    return GuestSuitePolicy.fromJson(data);
  }

  Future<GuestSuiteCalendarMonth> getCalendar(
    String buildingId,
    String suiteId,
    String month,
  ) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/buildings/$buildingId/guest-suites/$suiteId/calendar',
      queryParameters: {'month': month},
    );
    final data =
        response.data?['data'] as Map<String, dynamic>? ?? response.data!;
    return GuestSuiteCalendarMonth.fromJson(data);
  }

  Future<List<GuestSuiteReservation>> listMyReservations() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/guest-suite-reservations/my',
    );
    final data = response.data?['data'] as List<dynamic>? ?? const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(GuestSuiteReservation.fromJson)
        .toList();
  }

  Future<GuestSuiteReservation> createReservation({
    required String suiteId,
    required DateTime checkIn,
    required DateTime checkOut,
    String? notes,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/guest-suite-reservations',
      data: {
        'guest_suite_id': suiteId,
        'check_in_date': _date(checkIn),
        'check_out_date': _date(checkOut),
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
    );
    final data =
        response.data?['data'] as Map<String, dynamic>? ?? response.data!;
    return GuestSuiteReservation.fromJson(data);
  }

  Future<GuestSuiteReservation> cancelReservation(String reservationId) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/guest-suite-reservations/$reservationId/cancel',
    );
    final data =
        response.data?['data'] as Map<String, dynamic>? ?? response.data!;
    return GuestSuiteReservation.fromJson(data);
  }
}

String _date(DateTime date) {
  return '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}

String guestSuiteMonthKey(DateTime date) {
  return '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}';
}
