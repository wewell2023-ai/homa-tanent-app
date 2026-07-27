import 'package:flutter/foundation.dart';
import '../../../models/user.dart';
import '../../../shared/json_helpers.dart';
import '../../auth/models/domain_authority.dart';
import 'staff_building.dart';

class ResidentBuilding {
  const ResidentBuilding({
    required this.id,
    required this.name,
    this.slug,
    required this.membershipStatus,
    this.amenities = const [],
    this.address,
    this.floors,
    this.totalUnits,
    this.buildingLawsLink,
    this.verificationSettings,
  });

  final String id;
  final String name;
  final String? slug;
  final String membershipStatus;
  final List<String> amenities;
  final String? address;
  final int? floors;
  final int? totalUnits;
  final String? buildingLawsLink;
  final VerificationSettings? verificationSettings;

  factory ResidentBuilding.fromJson(Map<String, dynamic> json) {
    final addressMap = json['address'] as Map<String, dynamic>?;
    return ResidentBuilding(
      id: jsonString(json['id']),
      name: json['name'] as String,
      slug: jsonStringOrNull(json['slug']),
      membershipStatus: json['membership_status'] as String? ?? 'pending',
      amenities: (json['amenities'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      address:
          jsonStringOrNull(json['address']) ??
          jsonStringOrNull(json['full_address']) ??
          jsonStringOrNull(json['street_address']) ??
          jsonStringOrNull(addressMap?['line_1']) ??
          jsonStringOrNull(addressMap?['formatted']),
      floors:
          (json['floors'] as num?)?.toInt() ??
          (json['floor_count'] as num?)?.toInt(),
      totalUnits:
          (json['total_units'] as num?)?.toInt() ??
          (json['units_count'] as num?)?.toInt(),
      buildingLawsLink:
          jsonStringOrNull(json['building_laws_link']) ??
          jsonStringOrNull(json['bylaws_link']) ??
          jsonStringOrNull(json['rules_link']) ??
          jsonStringOrNull(json['building_laws_url']) ??
          jsonStringOrNull(json['bylaws_url']),
      verificationSettings:
          json['verification_settings'] is Map<String, dynamic>
          ? VerificationSettings.fromJson(
              json['verification_settings'] as Map<String, dynamic>,
            )
          : null,
    );
  }
}

class VerificationSettings {
  const VerificationSettings({
    required this.aiEnabled,
    required this.requireId,
    required this.requireFaceMatch,
    required this.autoApprovalEnabled,
    required this.autoApprovalScoreThreshold,
    required this.manualReviewRequiredBelow,
  });

  final bool aiEnabled;
  final bool requireId;
  final bool requireFaceMatch;
  final bool autoApprovalEnabled;
  final int autoApprovalScoreThreshold;
  final int manualReviewRequiredBelow;

  factory VerificationSettings.fromJson(Map<String, dynamic> json) {
    return VerificationSettings(
      aiEnabled: json['ai_enabled'] as bool? ?? false,
      requireId: json['require_id'] as bool? ?? true,
      requireFaceMatch: json['require_face_match'] as bool? ?? false,
      autoApprovalEnabled: json['auto_approval_enabled'] as bool? ?? false,
      autoApprovalScoreThreshold:
          (json['auto_approval_score_threshold'] as num?)?.toInt() ?? 90,
      manualReviewRequiredBelow:
          (json['manual_review_required_below'] as num?)?.toInt() ?? 90,
    );
  }
}

class UnitOccupancy {
  const UnitOccupancy({
    required this.unitId,
    this.unitNumber,
    this.parkingSlotNumber,
    this.parkingStalls = const [],
    this.buzzerCode,
    this.buildingId,
    this.buildingName,
    this.buildingAmenities = const [],
    this.buildingAddress,
    this.buildingFloors,
    this.buildingTotalUnits,
    this.buildingLawsLink,
    required this.role,
    required this.status,
    this.residentRole,
    this.lifecycleStatus,
    this.isOperational = true,
    this.occupancyStartDate,
    this.occupancyEndDate,
    this.occupancyExpiringInDays,
    this.termType,
    this.residentIdentityId,
    this.isHouseholdManager = false,
    this.canManageHousehold = false,
    this.canManageProperty = false,
    this.canUseBuildingServices = false,
    this.canViewFinancials = false,
    this.activeUnit = false,
    this.activeBuilding = false,
    this.currentPropertyOwner,
    this.currentHouseholdManager,
    this.buildingCapabilities = BuildingCapabilitiesDomain.empty,
  });

  final String unitId;
  final String? unitNumber;
  final String? parkingSlotNumber;
  final List<UnitParkingStall> parkingStalls;
  final String? buzzerCode;
  final String? buildingId;
  final String? buildingName;
  final List<String> buildingAmenities;
  final String? buildingAddress;
  final int? buildingFloors;
  final int? buildingTotalUnits;
  final String? buildingLawsLink;
  final String role;
  final String status;
  final String? residentRole;
  final String? lifecycleStatus;
  final bool isOperational;
  final String? occupancyStartDate;
  final String? occupancyEndDate;
  final int? occupancyExpiringInDays;
  final String? termType;
  final String? residentIdentityId;
  final bool isHouseholdManager;
  final bool canManageHousehold;
  final bool canManageProperty;
  final bool canUseBuildingServices;
  final bool canViewFinancials;
  final bool activeUnit;
  final bool activeBuilding;
  final DomainPerson? currentPropertyOwner;
  final DomainPerson? currentHouseholdManager;
  final BuildingCapabilitiesDomain buildingCapabilities;

  factory UnitOccupancy.fromJson(Map<String, dynamic> json) {
    final building = json['building'] as Map<String, dynamic>?;
    final addressMap = building?['address'] as Map<String, dynamic>?;
    return UnitOccupancy(
      unitId: jsonString(json['unit_id']),
      unitNumber: jsonStringOrNull(json['unit_number']),
      parkingSlotNumber: jsonStringOrNull(json['parking_slot_number']),
      parkingStalls: (json['parking_stalls'] as List<dynamic>? ?? [])
          .map((e) => UnitParkingStall.fromJson(e as Map<String, dynamic>))
          .toList(),
      buzzerCode: jsonStringOrNull(json['buzzer_code']),
      buildingId: jsonStringOrNull(json['building_id']),
      buildingName: json['building_name'] as String?,
      buildingAmenities: (json['building_amenities'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      buildingAddress:
          jsonStringOrNull(json['building_address']) ??
          jsonStringOrNull(building?['address']) ??
          jsonStringOrNull(building?['full_address']) ??
          jsonStringOrNull(addressMap?['line_1']) ??
          jsonStringOrNull(addressMap?['formatted']),
      buildingFloors:
          (json['building_floors'] as num?)?.toInt() ??
          (building?['floors'] as num?)?.toInt() ??
          (building?['floor_count'] as num?)?.toInt(),
      buildingTotalUnits:
          (json['building_total_units'] as num?)?.toInt() ??
          (building?['total_units'] as num?)?.toInt() ??
          (building?['units_count'] as num?)?.toInt(),
      buildingLawsLink:
          jsonStringOrNull(json['building_laws_link']) ??
          jsonStringOrNull(building?['building_laws_link']) ??
          jsonStringOrNull(building?['bylaws_link']) ??
          jsonStringOrNull(building?['rules_link']) ??
          jsonStringOrNull(building?['building_laws_url']) ??
          jsonStringOrNull(building?['bylaws_url']),
      role:
          jsonStringOrNull(json['resident_role']) ??
          jsonStringOrNull(json['role']) ??
          'resident',
      status:
          jsonStringOrNull(json['lifecycle_status']) ??
          jsonStringOrNull(json['status']) ??
          'active',
      residentRole:
          jsonStringOrNull(json['resident_role']) ??
          jsonStringOrNull(json['occupancy_status']),
      lifecycleStatus:
          jsonStringOrNull(json['lifecycle_status']) ??
          jsonStringOrNull(json['status']),
      isOperational:
          json['is_operational'] as bool? ??
          json['active_unit'] as bool? ??
          true,
      occupancyStartDate:
          jsonStringOrNull(json['occupancy_start_date']) ??
          jsonStringOrNull(json['start_date']),
      occupancyEndDate:
          jsonStringOrNull(json['occupancy_end_date']) ??
          jsonStringOrNull(json['end_date']),
      occupancyExpiringInDays: (json['occupancy_expiring_in_days'] as num?)
          ?.toInt(),
      termType:
          jsonStringOrNull(json['term_type']) ??
          jsonStringOrNull(json['occupancy_type']),
      residentIdentityId: jsonStringOrNull(json['resident_identity_id']),
      isHouseholdManager: json['is_household_manager'] as bool? ?? false,
      canManageHousehold: json['can_manage_household'] as bool? ?? false,
      canManageProperty: json['can_manage_property'] as bool? ?? false,
      canUseBuildingServices:
          json['can_use_building_services'] as bool? ?? false,
      canViewFinancials: json['can_view_financials'] as bool? ?? false,
      activeUnit: json['active_unit'] as bool? ?? false,
      activeBuilding: json['active_building'] as bool? ?? false,
      currentPropertyOwner:
          json['current_property_owner'] is Map<String, dynamic>
          ? DomainPerson.fromJson(
              json['current_property_owner'] as Map<String, dynamic>,
            )
          : null,
      currentHouseholdManager:
          json['current_household_manager'] is Map<String, dynamic>
          ? DomainPerson.fromJson(
              json['current_household_manager'] as Map<String, dynamic>,
            )
          : null,
      buildingCapabilities: BuildingCapabilitiesDomain.fromJson(
        json['building_capabilities'] as Map<String, dynamic>?,
      ),
    );
  }
}

class UnitParkingStall {
  const UnitParkingStall({
    required this.stallId,
    this.stallNumber,
    this.assignmentType,
    this.status,
  });

  final String stallId;
  final String? stallNumber;
  final String? assignmentType;
  final String? status;

  factory UnitParkingStall.fromJson(Map<String, dynamic> json) {
    return UnitParkingStall(
      stallId: jsonString(json['stall_id']),
      stallNumber: jsonStringOrNull(json['stall_number']),
      assignmentType: jsonStringOrNull(json['assignment_type']),
      status: jsonStringOrNull(json['status']),
    );
  }
}

class PendingClaim {
  const PendingClaim({
    required this.id,
    required this.status,
    required this.requestedRole,
    this.unitId,
    this.buildingId,
    this.submittedAt,
    this.rejectionReason,
    this.unitNumber,
    this.buildingName,
    this.ownerLivesInUnit,
  });

  final String id;
  final String status;
  final String requestedRole;
  final String? unitId;
  final String? buildingId;
  final DateTime? submittedAt;
  final String? rejectionReason;
  final String? unitNumber;
  final String? buildingName;
  final bool? ownerLivesInUnit;

  factory PendingClaim.fromJson(Map<String, dynamic> json) {
    final unit = json['unit'] as Map<String, dynamic>?;
    final building = json['building'] as Map<String, dynamic>?;
    final metadata = json['metadata'] as Map<String, dynamic>?;
    return PendingClaim(
      id: jsonString(json['id']),
      status: jsonEnumString(json['status'], fallback: 'pending'),
      requestedRole: jsonEnumString(
        json['requested_role'],
        fallback: 'resident',
      ),
      unitId:
          jsonStringOrNull(json['unit_id']) ?? jsonStringOrNull(unit?['id']),
      buildingId:
          jsonStringOrNull(json['building_id']) ??
          jsonStringOrNull(building?['id']) ??
          jsonStringOrNull(unit?['building_id']),
      submittedAt: DateTime.tryParse(
        jsonStringOrNull(json['created_at']) ?? '',
      ),
      rejectionReason:
          jsonStringOrNull(json['rejection_reason']) ??
          jsonStringOrNull(json['review_notes']),
      unitNumber: jsonStringOrNull(unit?['unit_number']),
      buildingName: building?['name'] as String?,
      ownerLivesInUnit:
          json['owner_lives_in_unit'] as bool? ??
          metadata?['owner_lives_in_unit'] as bool?,
    );
  }

  ClaimSummary toSummary() {
    return ClaimSummary(
      id: id,
      status: status,
      requestedRole: requestedRole,
      unitId: unitId,
      buildingId: buildingId,
      submittedAt: submittedAt,
      rejectionReason: rejectionReason,
      unitNumber: unitNumber,
      buildingName: buildingName,
      ownerLivesInUnit: ownerLivesInUnit,
    );
  }
}

class ClaimSummary {
  const ClaimSummary({
    required this.id,
    required this.status,
    required this.requestedRole,
    this.unitId,
    this.buildingId,
    this.submittedAt,
    this.rejectionReason,
    this.unitNumber,
    this.buildingName,
    this.ownerLivesInUnit,
  });

  final String id;
  final String status;
  final String requestedRole;
  final String? unitId;
  final String? buildingId;
  final DateTime? submittedAt;
  final String? rejectionReason;
  final String? unitNumber;
  final String? buildingName;
  final bool? ownerLivesInUnit;

  factory ClaimSummary.fromJson(Map<String, dynamic> json) {
    final unit = json['unit'] as Map<String, dynamic>?;
    final building = json['building'] as Map<String, dynamic>?;
    final metadata = json['metadata'] as Map<String, dynamic>?;
    return ClaimSummary(
      id: jsonString(json['id']),
      status: jsonEnumString(json['status'], fallback: 'pending'),
      requestedRole: jsonEnumString(
        json['requested_role'],
        fallback: 'resident',
      ),
      unitId:
          jsonStringOrNull(json['unit_id']) ?? jsonStringOrNull(unit?['id']),
      buildingId:
          jsonStringOrNull(json['building_id']) ??
          jsonStringOrNull(building?['id']) ??
          jsonStringOrNull(unit?['building_id']),
      submittedAt: DateTime.tryParse(
        jsonStringOrNull(json['created_at']) ?? '',
      ),
      rejectionReason:
          jsonStringOrNull(json['rejection_reason']) ??
          jsonStringOrNull(json['review_notes']),
      unitNumber: jsonStringOrNull(unit?['unit_number']),
      buildingName: building?['name'] as String?,
      ownerLivesInUnit:
          json['owner_lives_in_unit'] as bool? ??
          metadata?['owner_lives_in_unit'] as bool?,
    );
  }
}

class ResidentSession {
  const ResidentSession({
    required this.user,
    required this.onboardingState,
    this.activeBuildingId,
    this.activeUnitId,
    this.residentBuildings = const [],
    this.staffBuildings = const [],
    this.occupancies = const [],
    this.latestClaim,
    this.pendingClaims = const [],
    this.activeVerification,
    this.permissions = const [],
    this.capabilities = const [],
    this.buildingCapabilities = BuildingCapabilitiesDomain.empty,
  });

  final User user;
  final String onboardingState;
  final String? activeBuildingId;
  final String? activeUnitId;
  final List<ResidentBuilding> residentBuildings;
  final List<StaffBuilding> staffBuildings;
  final List<UnitOccupancy> occupancies;
  final ClaimSummary? latestClaim;
  final List<PendingClaim> pendingClaims;
  final List<String> permissions;
  final List<String> capabilities;
  final ActiveVerification? activeVerification;
  final BuildingCapabilitiesDomain buildingCapabilities;

  bool get isVerified =>
      onboardingState == 'verified_owner' ||
      onboardingState == 'verified_resident';

  bool get needsOnboarding =>
      onboardingState == 'unassigned' ||
      onboardingState == 'joined_building' ||
      onboardingState == 'rejected';

  bool get isPendingApproval => onboardingState == 'pending_approval';

  factory ResidentSession.fromJson(Map<String, dynamic> json) {
    final userJson = json['user'] as Map<String, dynamic>? ?? json;
    final onboardingStateRaw = json['onboarding_state'];
    try {
      debugPrint(
        '[ResidentSession.fromJson] onboarding_state raw=$onboardingStateRaw',
      );
    } catch (_) {}
    return ResidentSession(
      user: User.fromJson(userJson),
      onboardingState: jsonEnumString(
        json['onboarding_state'],
        fallback: 'unassigned',
      ),
      activeBuildingId: jsonStringOrNull(json['active_building_id']),
      activeUnitId: jsonStringOrNull(json['active_unit_id']),
      residentBuildings: (json['resident_buildings'] as List<dynamic>? ?? [])
          .map((e) => ResidentBuilding.fromJson(e as Map<String, dynamic>))
          .toList(),
      staffBuildings: (json['staff_buildings'] as List<dynamic>? ?? [])
          .map((e) => StaffBuilding.fromJson(e as Map<String, dynamic>))
          .toList(),
      occupancies: (json['occupancies'] as List<dynamic>? ?? [])
          .map((e) => UnitOccupancy.fromJson(e as Map<String, dynamic>))
          .toList(),
      latestClaim: json['latest_claim'] is Map<String, dynamic>
          ? ClaimSummary.fromJson(json['latest_claim'] as Map<String, dynamic>)
          : null,
      pendingClaims: (json['pending_claims'] as List<dynamic>? ?? [])
          .map((e) => PendingClaim.fromJson(e as Map<String, dynamic>))
          .toList(),
      activeVerification: json['active_verification'] is Map<String, dynamic>
          ? ActiveVerification.fromJson(
              json['active_verification'] as Map<String, dynamic>,
            )
          : null,
      permissions: (json['permissions'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      capabilities: (json['capabilities'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      buildingCapabilities: BuildingCapabilitiesDomain.fromJson(
        json['building_capabilities'] as Map<String, dynamic>?,
      ),
    );
  }
}

class ActiveVerification {
  const ActiveVerification({
    required this.id,
    required this.status,
    required this.verificationType,
    this.buildingId,
    this.unitId,
  });

  final String id;
  final String status;
  final String verificationType;
  final String? buildingId;
  final String? unitId;

  factory ActiveVerification.fromJson(Map<String, dynamic> json) {
    return ActiveVerification(
      id: json['id'] as String,
      status: json['status'] as String,
      verificationType:
          json['verification_type'] as String? ?? json['type'] as String? ?? '',
      buildingId: json['building_id'] as String?,
      unitId: json['unit_id'] as String?,
    );
  }
}
