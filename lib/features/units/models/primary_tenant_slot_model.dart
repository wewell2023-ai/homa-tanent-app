import '../../../shared/json_helpers.dart';

enum PrimaryTenantSlotState {
  slotOpen('slot_open'),
  configured('configured'),
  invitationPending('invitation_pending'),
  accepted('accepted'),
  occupied('occupied'),
  movingOut('moving_out'),
  vacant('vacant');

  const PrimaryTenantSlotState(this.value);

  final String value;

  static PrimaryTenantSlotState fromJson(String? value) {
    return PrimaryTenantSlotState.values.firstWhere(
      (state) => state.value == value,
      orElse: () => PrimaryTenantSlotState.slotOpen,
    );
  }

  bool get isDraftEditable => switch (this) {
    PrimaryTenantSlotState.slotOpen => true,
    PrimaryTenantSlotState.configured => true,
    PrimaryTenantSlotState.invitationPending => true,
    PrimaryTenantSlotState.accepted => false,
    PrimaryTenantSlotState.occupied => false,
    PrimaryTenantSlotState.movingOut => false,
    PrimaryTenantSlotState.vacant => true,
  };

  bool get allowsInvitationDelivery => switch (this) {
    PrimaryTenantSlotState.slotOpen => true,
    PrimaryTenantSlotState.configured => true,
    PrimaryTenantSlotState.vacant => true,
    PrimaryTenantSlotState.invitationPending => false,
    PrimaryTenantSlotState.accepted => false,
    PrimaryTenantSlotState.occupied => false,
    PrimaryTenantSlotState.movingOut => false,
  };

  bool get isOperationalPrimary => switch (this) {
    PrimaryTenantSlotState.occupied => true,
    PrimaryTenantSlotState.movingOut => true,
    _ => false,
  };
}

const primaryTenantTermTypeValues = <String>[
  'fixed_term',
  'month_to_month',
  'permanent',
];

class PrimaryTenantPermissionDraft {
  const PrimaryTenantPermissionDraft({
    required this.permission,
    required this.granted,
    this.policy,
  });

  final String permission;
  final bool granted;
  final Map<String, dynamic>? policy;

  factory PrimaryTenantPermissionDraft.fromJson(Map<String, dynamic> json) {
    return PrimaryTenantPermissionDraft(
      permission: jsonString(json['permission']),
      granted: json['granted'] as bool? ?? false,
      policy: json['policy'] is Map<String, dynamic>
          ? json['policy'] as Map<String, dynamic>
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'permission': permission,
      'granted': granted,
      if (policy != null) 'policy': policy,
    };
  }
}

class PrimaryTenantInvitation {
  const PrimaryTenantInvitation({
    required this.id,
    required this.status,
    this.plainToken,
    this.inviteUrl,
    this.expiresAt,
    this.inviteRole,
    this.maxUses = 1,
    this.usedCount = 0,
    this.recipientEmail,
    this.deliveryChannel,
    this.invitationLifecycleStatus,
  });

  final String id;
  final String status;
  final String? plainToken;
  final String? inviteUrl;
  final String? expiresAt;
  final String? inviteRole;
  final int maxUses;
  final int usedCount;
  final String? recipientEmail;
  final String? deliveryChannel;
  final String? invitationLifecycleStatus;

  factory PrimaryTenantInvitation.fromJson(Map<String, dynamic> json) {
    return PrimaryTenantInvitation(
      id: json['id']?.toString() ?? '',
      status: jsonStringOrNull(json['status']) ?? '',
      plainToken: jsonStringOrNull(json['plain_token']),
      inviteUrl: jsonStringOrNull(json['invite_url']),
      expiresAt: jsonStringOrNull(json['expires_at']),
      inviteRole: jsonStringOrNull(json['invite_role']),
      maxUses: (json['max_uses'] as num?)?.toInt() ?? 1,
      usedCount: (json['used_count'] as num?)?.toInt() ?? 0,
      recipientEmail: jsonStringOrNull(json['recipient_email']),
      deliveryChannel: jsonStringOrNull(json['delivery_channel']),
      invitationLifecycleStatus: jsonStringOrNull(
        json['invitation_lifecycle_status'],
      ),
    );
  }
}

class PrimaryTenantOccupancySummary {
  const PrimaryTenantOccupancySummary({
    required this.id,
    required this.lifecycleStatus,
    required this.isOperational,
    this.startDate,
    this.endDate,
    this.occupancyExpiringInDays,
    this.userId,
    this.residentIdentityId,
    this.residentRole,
    this.tenantTier,
  });

  final String id;
  final String lifecycleStatus;
  final bool isOperational;
  final String? startDate;
  final String? endDate;
  final int? occupancyExpiringInDays;
  final String? userId;
  final String? residentIdentityId;
  final String? residentRole;
  final String? tenantTier;

  factory PrimaryTenantOccupancySummary.fromJson(Map<String, dynamic> json) {
    return PrimaryTenantOccupancySummary(
      id: json['id']?.toString() ?? '',
      lifecycleStatus:
          jsonStringOrNull(json['lifecycle_status']) ??
          jsonStringOrNull(json['status']) ??
          'pending',
      isOperational:
          json['is_operational'] as bool? ??
          _isOperationalLifecycle(
            jsonStringOrNull(json['lifecycle_status']) ??
                jsonStringOrNull(json['status']),
          ) ??
          false,
      startDate: jsonStringOrNull(json['start_date']),
      endDate: jsonStringOrNull(json['end_date']),
      occupancyExpiringInDays: (json['occupancy_expiring_in_days'] as num?)
          ?.toInt(),
      userId: jsonStringOrNull(json['user_id']),
      residentIdentityId: jsonStringOrNull(json['resident_identity_id']),
      residentRole: jsonStringOrNull(json['resident_role']),
      tenantTier: jsonStringOrNull(json['tenant_tier']),
    );
  }

  static bool? _isOperationalLifecycle(String? lifecycle) {
    return switch (lifecycle) {
      'active' => true,
      'moving_out' => true,
      'pending' => false,
      'expired' => false,
      'ended' => false,
      _ => null,
    };
  }
}

class PrimaryTenantSlot {
  const PrimaryTenantSlot({
    required this.id,
    required this.unitId,
    required this.slotState,
    this.buildingId,
    this.residentIdentityId,
    this.occupancyStartDate,
    this.occupancyEndDate,
    this.termType,
    this.residentRole,
    this.draftPermissions = const [],
    this.draftNotes,
    this.recipientEmail,
    this.currentOccupancyId,
    this.activeUnitInviteId,
    this.lastAcceptedUnitInviteId,
    this.isEditable = false,
    this.occupiedAt,
    this.vacatedAt,
    this.updatedAt,
    this.activeInvitation,
    this.invitationHistory = const [],
    this.currentOccupancy,
  });

  final String id;
  final String unitId;
  final String? buildingId;
  final PrimaryTenantSlotState slotState;
  final String? residentIdentityId;
  final String? occupancyStartDate;
  final String? occupancyEndDate;
  final String? termType;
  final String? residentRole;
  final List<PrimaryTenantPermissionDraft> draftPermissions;
  final String? draftNotes;
  final String? recipientEmail;
  final String? currentOccupancyId;
  final String? activeUnitInviteId;
  final String? lastAcceptedUnitInviteId;
  final bool isEditable;
  final String? occupiedAt;
  final String? vacatedAt;
  final String? updatedAt;
  final PrimaryTenantInvitation? activeInvitation;
  final List<PrimaryTenantInvitation> invitationHistory;
  final PrimaryTenantOccupancySummary? currentOccupancy;

  factory PrimaryTenantSlot.fromJson(Map<String, dynamic> json) {
    final draftPermissions = _parsePermissions(json['draft_permissions']);
    final activeInvitationJson = json['active_invitation'];
    final invitationHistoryJson = json['invitation_history'];
    final currentOccupancyJson = json['current_occupancy'];

    return PrimaryTenantSlot(
      id: json['id']?.toString() ?? '',
      unitId: json['unit_id']?.toString() ?? '',
      buildingId: jsonStringOrNull(json['building_id']),
      slotState: PrimaryTenantSlotState.fromJson(
        jsonStringOrNull(json['slot_state']),
      ),
      residentIdentityId: jsonStringOrNull(json['resident_identity_id']),
      occupancyStartDate: jsonStringOrNull(json['occupancy_start_date']),
      occupancyEndDate: jsonStringOrNull(json['occupancy_end_date']),
      termType:
          jsonStringOrNull(json['term_type']) ??
          jsonStringOrNull(json['occupancy_type']),
      residentRole: jsonStringOrNull(json['resident_role']),
      draftPermissions: draftPermissions,
      draftNotes:
          jsonStringOrNull(json['draft_notes']) ??
          jsonStringOrNull(json['invitation_notes']),
      recipientEmail: jsonStringOrNull(json['recipient_email']),
      currentOccupancyId: jsonStringOrNull(json['current_occupancy_id']),
      activeUnitInviteId: jsonStringOrNull(json['active_unit_invite_id']),
      lastAcceptedUnitInviteId: jsonStringOrNull(
        json['last_accepted_unit_invite_id'],
      ),
      isEditable: json['is_editable'] as bool? ?? false,
      occupiedAt: jsonStringOrNull(json['occupied_at']),
      vacatedAt: jsonStringOrNull(json['vacated_at']),
      updatedAt: jsonStringOrNull(json['updated_at']),
      activeInvitation: activeInvitationJson is Map<String, dynamic>
          ? PrimaryTenantInvitation.fromJson(activeInvitationJson)
          : null,
      invitationHistory: invitationHistoryJson is List
          ? invitationHistoryJson
                .whereType<Map<String, dynamic>>()
                .map(PrimaryTenantInvitation.fromJson)
                .toList()
          : const [],
      currentOccupancy: currentOccupancyJson is Map<String, dynamic>
          ? PrimaryTenantOccupancySummary.fromJson(currentOccupancyJson)
          : null,
    );
  }

  bool get canEditDraft => slotState.isDraftEditable && isEditable;

  bool get canDeliverInvitation =>
      slotState.allowsInvitationDelivery && activeUnitInviteId == null;

  bool get hasOperationalPrimaryOccupancy =>
      currentOccupancy?.isOperational == true;

  bool get isInvitationPending =>
      slotState == PrimaryTenantSlotState.invitationPending;

  bool get isAccepted => slotState == PrimaryTenantSlotState.accepted;

  bool get isOccupied => slotState == PrimaryTenantSlotState.occupied;

  bool get isMovingOut => slotState == PrimaryTenantSlotState.movingOut;

  bool get isVacant => slotState == PrimaryTenantSlotState.vacant;

  static List<PrimaryTenantPermissionDraft> _parsePermissions(dynamic raw) {
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(PrimaryTenantPermissionDraft.fromJson)
          .toList();
    }

    if (raw is Map) {
      return raw.entries
          .map(
            (entry) => PrimaryTenantPermissionDraft(
              permission: entry.key.toString(),
              granted: entry.value is bool ? entry.value as bool : true,
            ),
          )
          .toList();
    }

    return const [];
  }
}
