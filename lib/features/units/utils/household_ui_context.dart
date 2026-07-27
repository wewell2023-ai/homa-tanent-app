import '../../auth/models/domain_authority.dart';
import '../../auth/utils/property_access.dart';
import '../../onboarding/models/resident_session.dart';
import '../services/household_service.dart';

/// Product-facing household role context for Flutter UI only.
class HouseholdUiContext {
  const HouseholdUiContext({
    required this.currentUserId,
    required this.members,
    required this.access,
    required this.occupancy,
  });

  final String? currentUserId;
  final List<HouseholdMember> members;
  final PropertyAccess access;
  final UnitOccupancy? occupancy;

  factory HouseholdUiContext.fromSession({
    required String unitId,
    required List<HouseholdMember> members,
    ResidentSession? resident,
  }) {
    UnitOccupancy? occupancy;
    if (resident != null) {
      for (final row in resident.occupancies) {
        if (row.unitId == unitId) {
          occupancy = row;
          break;
        }
      }
    }

    return HouseholdUiContext(
      currentUserId: resident?.user.id,
      members: members,
      access: PropertyAccess.fromSession(session: resident, unitId: unitId),
      occupancy: occupancy,
    );
  }

  DomainPerson? get currentPropertyOwner => occupancy?.currentPropertyOwner;

  DomainPerson? get currentHouseholdManager =>
      occupancy?.currentHouseholdManager;

  bool get isPropertyOwner => access.canManageProperty;

  List<HouseholdMember> get householdMembers {
    final ownerId = currentPropertyOwner?.id;
    final managerId = currentHouseholdManager?.id;
    return members.where((member) {
      if (ownerId != null && member.userId == ownerId) return false;
      if (managerId != null && member.userId == managerId) return false;
      if (member.isHouseholdManager) return false;
      return true;
    }).toList();
  }

  bool get hasAssignedManager =>
      currentHouseholdManager != null && !currentHouseholdManager!.isEmpty;

  bool get isCurrentUserManager => access.isHouseholdManager;

  bool get isCurrentUserMemberOnly => access.isHouseholdMemberOnly;

  bool get canManageHousehold => access.canManageHousehold;

  bool get canAssignManager => access.canManageProperty;

  bool get canInvitePropertyOwner => access.canManageProperty;

  bool get canInviteHouseholdMembers => access.canInviteMembers;
}
