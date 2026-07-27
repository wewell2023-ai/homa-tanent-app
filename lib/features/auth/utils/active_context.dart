import '../../onboarding/models/resident_session.dart';

/// Canonical active building/unit context from /auth/me.
class ActiveContext {
  const ActiveContext({
    this.activeBuildingId,
    this.activeUnitId,
    this.activeOccupancy,
  });

  final String? activeBuildingId;
  final String? activeUnitId;
  final UnitOccupancy? activeOccupancy;

  /// Resolves the session's canonical active context without scanning occupancies.
  static ActiveContext current(
    ResidentSession? session, {
    String? buildingIdOverride,
    String? unitIdOverride,
  }) {
    if (session == null) {
      return const ActiveContext();
    }

    final resolvedUnitId = unitIdOverride ?? session.activeUnitId;
    final resolvedBuildingId = buildingIdOverride ?? session.activeBuildingId;

    UnitOccupancy? occupancy;
    if (resolvedUnitId != null && resolvedUnitId.isNotEmpty) {
      for (final row in session.occupancies) {
        if (row.unitId == resolvedUnitId) {
          occupancy = row;
          break;
        }
      }
    }

    if (occupancy == null && resolvedBuildingId != null) {
      for (final row in session.occupancies) {
        if (row.activeUnit) {
          occupancy = row;
          break;
        }
      }
    }

    return ActiveContext(
      activeBuildingId: resolvedBuildingId ?? occupancy?.buildingId,
      activeUnitId: resolvedUnitId ?? occupancy?.unitId,
      activeOccupancy: occupancy,
    );
  }
}
