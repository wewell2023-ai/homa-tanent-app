import '../models/domain_authority.dart';
import '../../onboarding/models/resident_session.dart';
import 'active_context.dart';

/// UI-only access helpers derived from /auth/me domain authority fields.
class PropertyAccess {
  const PropertyAccess._({
    required this.context,
    required this.caps,
    required this.occupancy,
    required this.isHouseholdManager,
  });

  final ActiveContext context;
  final BuildingCapabilitiesDomain caps;
  final UnitOccupancy? occupancy;
  final bool isHouseholdManager;

  factory PropertyAccess.fromSession({
    ResidentSession? session,
    String? unitId,
    String? buildingId,
  }) {
    final activeContext = ActiveContext.current(
      session,
      buildingIdOverride: buildingId,
      unitIdOverride: unitId,
    );

    UnitOccupancy? occupancy = activeContext.activeOccupancy;
    if (unitId != null && session != null) {
      for (final row in session.occupancies) {
        if (row.unitId == unitId) {
          occupancy = row;
          break;
        }
      }
    }

    final caps = _capabilitiesFor(session: session, occupancy: occupancy);

    return PropertyAccess._(
      context: activeContext,
      caps: caps,
      occupancy: occupancy,
      isHouseholdManager: occupancy?.isHouseholdManager ?? false,
    );
  }

  ActiveContext get activeContext => context;

  String? get activeBuildingId => context.activeBuildingId;

  String? get activeUnitId => context.activeUnitId;

  UnitOccupancy? get activeOccupancy => occupancy;

  bool get hasActiveOccupancy => occupancy != null;

  bool get isPropertyOwner => caps.canManageProperty;

  bool get isCurrentOccupant => hasActiveOccupancy;

  bool get isAbsenteeOwner => caps.canManageProperty && !hasActiveOccupancy;

  bool get isHouseholdMember =>
      hasActiveOccupancy && !isHouseholdManager && !caps.canManageProperty;

  bool get canManageProperty => caps.canManageProperty;

  bool get canUseBuildingServices => caps.canUseServices;

  bool get canUseGuestSuite => canUseBuildingServices;

  bool get canUseVisitorParking => canUseBuildingServices;

  bool get canCreateMaintenance => canUseBuildingServices;

  bool get canManageHousehold => caps.canManageHousehold;

  bool get canInviteMembers => caps.canManageHousehold;

  bool get canReserveAmenities => caps.canUseServices;

  bool get canViewFinancials => caps.canViewFinancials;

  bool get shouldShowFinancialsShortcut =>
      caps.canManageProperty || caps.canViewFinancials;

  bool get financialsShortcutEnabled =>
      caps.canManageProperty || caps.canViewFinancials;

  bool get canSubmitMoves => caps.canUseServices;

  bool get canAccessMoveCenter => canSubmitMoves;

  bool get canSubmitVerifications => caps.canUseServices;

  bool get canViewPropertyDocuments => caps.canManageProperty;

  bool get canViewResidentDocuments => caps.canUseServices;

  bool get canAccessDocuments =>
      canViewResidentDocuments || canViewPropertyDocuments;

  bool get canAccessAnnouncements => true;

  bool get canAccessConversations => true;

  bool get isHouseholdMemberOnly => isHouseholdMember;

  String get productRoleLabel {
    final role = (occupancy?.residentRole ?? occupancy?.role ?? '').toLowerCase();
    if (isPropertyOwner || role.contains('owner')) return 'Owner';
    if (role.contains('tenant')) return 'Tenant';
    return 'Resident';
  }

  static BuildingCapabilitiesDomain _capabilitiesFor({
    required ResidentSession? session,
    required UnitOccupancy? occupancy,
  }) {
    if (occupancy != null) {
      if (!occupancy.buildingCapabilities.isEmpty) {
        return occupancy.buildingCapabilities;
      }
      return BuildingCapabilitiesDomain(
        canManageProperty: occupancy.canManageProperty,
        canManageHousehold: occupancy.canManageHousehold,
        canUseServices: occupancy.canUseBuildingServices,
        canViewFinancials: occupancy.canViewFinancials,
      );
    }
    return session?.buildingCapabilities ?? BuildingCapabilitiesDomain.empty;
  }
}

extension on BuildingCapabilitiesDomain {
  bool get isEmpty =>
      !canManageProperty &&
      !canManageHousehold &&
      !canUseServices &&
      !canViewFinancials;
}
