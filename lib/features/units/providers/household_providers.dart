import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/cache/operational_cache.dart';
import '../../../core/cache/operational_fetch.dart';
import '../../../services/api/dio_provider.dart';
import '../services/units_service.dart';
import '../services/household_service.dart';

final householdMembersProvider = FutureProvider.autoDispose
    .family<List<HouseholdMember>, String>((ref, unitId) async {
  final dio = ref.watch(dioProvider);
  return fetchOperationalList(
    ref: ref,
    cacheKey: OperationalCacheKeys.householdMembers(unitId),
    fetchMaps: () async {
      final response = await dio.get<Map<String, dynamic>>(
        '/units/$unitId/household/members',
      );
      final data = response.data?['data'];
      if (data is! List) return [];
      return data.cast<Map<String, dynamic>>();
    },
    parse: HouseholdMember.fromJson,
  );
});

final householdInvitesProvider = FutureProvider.autoDispose
    .family<List<UnitInvite>, String>((ref, unitId) async {
  final dio = ref.watch(dioProvider);
  return fetchOperationalList(
    ref: ref,
    cacheKey: OperationalCacheKeys.householdInvites(unitId),
    fetchMaps: () async {
      final response =
          await dio.get<Map<String, dynamic>>('/unit-invites/my');
      final data = response.data?['data'];
      if (data is! List) return [];
      return data
          .cast<Map<String, dynamic>>()
          .where((m) => m['unit_id']?.toString() == unitId)
          .toList();
    },
    parse: UnitInvite.fromJson,
  );
});

final unitOverviewProvider =
    FutureProvider.autoDispose.family<Map<String, dynamic>, String>((
      ref,
      unitId,
    ) async {
  final units = await ref.watch(unitsServiceProvider).listMyUnits();
  for (final unit in units) {
    if (unit['unit_id']?.toString() == unitId) {
      return unit;
    }
  }
  return const <String, dynamic>{};
});

final householdHistoryProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, unitId) async {
  final dio = ref.watch(dioProvider);
  return fetchOperationalList(
    ref: ref,
    cacheKey: 'household_history_$unitId',
    fetchMaps: () async {
      final response = await dio.get<Map<String, dynamic>>(
        '/units/$unitId/household/history',
      );
      final data = response.data?['data'];
      if (data is! List) return [];
      return data.cast<Map<String, dynamic>>();
    },
    parse: (json) => Map<String, dynamic>.from(json),
  );
});
