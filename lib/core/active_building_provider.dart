import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/auth/providers/auth_provider.dart';
import '../features/auth/utils/active_context.dart';
import 'selected_unit_provider.dart';

/// Active building for resident home (membership or occupancy).
final activeBuildingIdProvider = Provider.autoDispose<String?>((ref) {
  final selectedBuildingId = ref.watch(selectedActiveBuildingIdProvider);
  if (selectedBuildingId != null && selectedBuildingId.isNotEmpty) {
    return selectedBuildingId;
  }

  final session = ref.watch(authProvider).resident;
  if (session == null) return null;

  final fromSession = session.activeBuildingId;
  if (fromSession != null && fromSession.isNotEmpty) {
    return fromSession;
  }

  final fromMembership = session.residentBuildings.firstOrNull?.id;
  if (fromMembership != null && fromMembership.isNotEmpty) {
    return fromMembership;
  }

  return ActiveContext.current(session).activeBuildingId;
});

/// User-selected building override for the current session.
final selectedActiveBuildingIdProvider = StateProvider<String?>((ref) => null);

/// Canonical active unit id from /auth/me.
final activeUnitIdProvider = Provider.autoDispose<String?>((ref) {
  final selectedUnitId = ref.watch(selectedActiveUnitIdProvider);
  final session = ref.watch(authProvider).resident;
  if (session == null) return null;
  final activeBuildingId = ref.watch(activeBuildingIdProvider);

  if (selectedUnitId != null && selectedUnitId.isNotEmpty) {
    for (final row in session.occupancies) {
      if (row.unitId == selectedUnitId &&
          (activeBuildingId == null || row.buildingId == activeBuildingId)) {
        return selectedUnitId;
      }
    }
  }

  return ActiveContext.current(
    session,
    buildingIdOverride: activeBuildingId,
  ).activeUnitId;
});

/// Amenity slugs configured on the active building profile (gym, pool, etc.).
final activeBuildingAmenitiesProvider = Provider.autoDispose<List<String>>((
  ref,
) {
  final session = ref.watch(authProvider).resident;
  final buildingId = ref.watch(activeBuildingIdProvider);
  if (session == null || buildingId == null) {
    return const [];
  }

  final membership = session.residentBuildings
      .where((b) => b.id == buildingId)
      .firstOrNull;
  if (membership != null && membership.amenities.isNotEmpty) {
    return membership.amenities;
  }

  final occupancy = ActiveContext.current(
    session,
    buildingIdOverride: buildingId,
  ).activeOccupancy;
  if (occupancy != null && occupancy.buildingAmenities.isNotEmpty) {
    return occupancy.buildingAmenities;
  }

  return membership?.amenities ?? occupancy?.buildingAmenities ?? const [];
});
