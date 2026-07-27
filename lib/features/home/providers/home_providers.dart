import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/cache/operational_cache.dart';
import '../../../core/cache/operational_fetch.dart';
import '../../../core/active_building_provider.dart';
import '../../../core/debug/trace_401.dart';
import '../../../core/debug/auth_debug.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/utils/property_access.dart';
import '../../../services/api/dio_provider.dart';
import '../../announcements/services/announcements_service.dart';
import '../models/resident_dashboard.dart';
import '../services/resident_dashboard_service.dart';
import 'package:flutter/foundation.dart';

final residentDashboardProvider = FutureProvider.autoDispose<ResidentDashboard>(
  (ref) async {
    final auth = ref.watch(authProvider);
    final buildingId = ref.watch(activeBuildingIdProvider);
    if (!auth.isAuthenticated || buildingId == null || buildingId.isEmpty) {
      return const ResidentDashboard(
        buildingId: '',
        generatedAt: null,
        metrics: ResidentDashboardMetrics(),
        sections: ResidentDashboardSections(
          myHome: DashboardSection(),
          myRequests: DashboardSection(),
          messages: DashboardSection(),
          announcements: DashboardSection(),
          upcomingMaintenance: DashboardSection(),
          documentsVerification: DashboardSection(),
          billingSummary: BillingDashboardSection(),
        ),
        actionCenter: [],
        recentActivity: [],
      );
    }
    try {
      return await ref.watch(residentDashboardServiceProvider).fetch();
    } on DioException catch (error, stackTrace) {
      logDioException(error, stackTrace);
      log401Trace('residentDashboardProvider', error, stackTrace: stackTrace);
      rethrow;
    }
  },
);

final residentAnnouncementsProvider =
    FutureProvider.autoDispose<List<BuildingAnnouncement>>((ref) async {
      final dio = ref.watch(dioProvider);
      return fetchOperationalList(
        ref: ref,
        cacheKey: OperationalCacheKeys.announcements,
        fetchMaps: () async {
          final response = await dio.get<Map<String, dynamic>>(
            '/announcements',
          );
          final data = response.data?['data'];
          if (data is! List) {
            return [];
          }

          return data.cast<Map<String, dynamic>>();
        },
        parse: BuildingAnnouncement.fromJson,
      );
    });

final unitAnnouncementsProvider =
    FutureProvider.autoDispose<List<BuildingAnnouncement>>((ref) async {
      final auth = ref.watch(authProvider);
      final buildingId = ref.watch(activeBuildingIdProvider);
      final unitId = ref.watch(activeUnitIdProvider);
      if (!auth.isAuthenticated ||
          buildingId == null ||
          buildingId.isEmpty ||
          unitId == null ||
          unitId.isEmpty) {
        return const [];
      }

      final access = PropertyAccess.fromSession(
        session: auth.resident,
        unitId: unitId,
        buildingId: buildingId,
      );
      final occupancyRole =
          access.activeOccupancy?.residentRole ??
          access.activeOccupancy?.role ??
          access.productRoleLabel;
      final dio = ref.watch(dioProvider);
      final queryParameters = <String, dynamic>{
        'building_id': buildingId,
        'unit_id': unitId,
        'occupancy_role': occupancyRole.toString().toLowerCase(),
      };

      if (kDebugMode) {
        debugPrint(
          'UNIT_CONTEXT unit_id=$unitId '
          'unit_number=${_selectedUnitNumber(ref)} '
          'buildingId=$buildingId '
          'occupancyRole=${occupancyRole.toString().toLowerCase()}',
        );
        debugPrint(
          'UNIT_API /announcements queryParams=$queryParameters',
        );
      }

      final response = await dio.get<Map<String, dynamic>>(
        '/announcements',
        queryParameters: queryParameters,
      );
      if (kDebugMode) {
        debugPrint('UNIT_API_ENDPOINT ${response.requestOptions.uri}');
      }
      final data = response.data?['data'];
      if (data is! List) {
        if (kDebugMode) {
          debugPrint('RAW_TITLES=[]');
          debugPrint('FILTERED_TITLES=[]');
        }
        return const [];
      }

      final rawAnnouncements = data
          .whereType<Map<String, dynamic>>()
          .map(BuildingAnnouncement.fromJson)
          .toList();

      if (kDebugMode) {
        debugPrint(
          'RAW_TITLES=${rawAnnouncements.map((a) => a.title).toList()}',
        );
        for (final announcement in rawAnnouncements) {
          debugPrint(
            'RAW_ASSIGNMENT id=${announcement.id} '
            'title=${announcement.title} '
            'all_units=${announcement.allUnits} '
            'unit_ids=${announcement.unitIds} '
            'audience=${announcement.audience} '
            'audiences=${announcement.audiences} '
            'type=${announcement.type} '
            'priority=${announcement.priority} '
            'status=${announcement.isScheduled ? 'Scheduled' : 'Published'}',
          );
        }
      }

      final announcements = rawAnnouncements;

      final filtered = announcements
          .where(
            (announcement) => _announcementTargetsCurrentUnit(
              announcement,
              unitId: unitId,
              roleLabel: access.productRoleLabel,
            ),
          )
          .toList();

      if (kDebugMode) {
        debugPrint(
          'Displayed Unit announcements for unit $unitId: '
          '${filtered.map((a) => a.title).toList()}',
        );
        debugPrint('FILTERED_TITLES=${filtered.map((a) => a.title).toList()}');
      }

      return filtered;
    });

bool _announcementTargetsCurrentUnit(
  BuildingAnnouncement announcement, {
  required String unitId,
  required String roleLabel,
}) {
  if (!announcement.unitIds.contains(unitId)) {
    return false;
  }

  return _audienceMatchesRole(announcement.audiences, roleLabel);
}

bool _audienceMatchesRole(List<String> audiences, String roleLabel) {
  final normalized = audiences.map((a) => a.trim().toLowerCase()).toSet();
  if (normalized.isEmpty) {
    return false;
  }

  final roleAudiences = switch (roleLabel.toLowerCase()) {
    'owner' => const {'owners'},
    'tenant' => const {'tenants'},
    _ => const {'tenants'},
  };

  return normalized.intersection(roleAudiences).isNotEmpty;
}

String? _selectedUnitNumber(Ref ref) {
  final selectedUnitId = ref.read(activeUnitIdProvider);
  final session = ref.read(authProvider).resident;
  if (selectedUnitId == null || selectedUnitId.isEmpty || session == null) {
    return null;
  }

  for (final row in session.occupancies) {
    if (row.unitId == selectedUnitId) {
      return row.unitNumber;
    }
  }

  return null;
}
