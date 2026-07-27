class HouseholdJoinRequest {
  const HouseholdJoinRequest({
    required this.id,
    required this.buildingId,
    required this.unitId,
    required this.requesterUserId,
    required this.requestedRole,
    required this.status,
    this.requestedAt,
    this.approvedAt,
    this.verifiedAt,
    this.rejectedAt,
    this.unitInviteId,
    this.requesterName,
    this.requesterEmail,
    this.unitNumber,
    this.buildingName,
  });

  final String id;
  final String buildingId;
  final String unitId;
  final String requesterUserId;
  final String requestedRole;
  final String status;
  final String? requestedAt;
  final String? approvedAt;
  final String? verifiedAt;
  final String? rejectedAt;
  final String? unitInviteId;
  final String? requesterName;
  final String? requesterEmail;
  final String? unitNumber;
  final String? buildingName;

  bool get isPending => status == 'pending';
  bool get isWaitingForInviteAccept => status == 'waiting_for_invite_accept';
  bool get isVerified => status == 'verified';
  bool get isTerminal =>
      status == 'verified' ||
      status == 'rejected' ||
      status == 'expired' ||
      status == 'cancelled';

  factory HouseholdJoinRequest.fromJson(Map<String, dynamic> json) {
    final requester = json['requester'] as Map<String, dynamic>?;
    final unit = json['unit'] as Map<String, dynamic>?;
    final building = json['building'] as Map<String, dynamic>?;

    return HouseholdJoinRequest(
      id: json['id']?.toString() ?? '',
      buildingId: json['building_id']?.toString() ?? '',
      unitId: json['unit_id']?.toString() ?? '',
      requesterUserId: json['requester_user_id']?.toString() ?? '',
      requestedRole: json['requested_role'] as String? ?? '',
      status: json['status'] as String? ?? '',
      requestedAt: json['requested_at'] as String?,
      approvedAt: json['approved_at'] as String?,
      verifiedAt: json['verified_at'] as String?,
      rejectedAt: json['rejected_at'] as String?,
      unitInviteId: json['unit_invite_id']?.toString(),
      requesterName: requester?['name'] as String?,
      requesterEmail: requester?['email'] as String?,
      unitNumber: unit?['unit_number'] as String?,
      buildingName: building?['name'] as String?,
    );
  }

  static String roleLabel(String role) {
    return switch (role) {
      'owner' => 'Owner',
      'tenant' => 'Renter',
      'tenant_member' => 'Renter',
      'resident' => 'Living here',
      _ => 'Living here',
    };
  }

  static String humanStatusLabel(String status) {
    return switch (status) {
      'pending' => 'Waiting for approval',
      'waiting_for_invite_accept' => 'Almost done',
      'verified' => 'You\'re connected',
      'rejected' => 'Not approved',
      'cancelled' => 'Cancelled',
      'expired' => 'Expired',
      _ => status.replaceAll('_', ' '),
    };
  }
}
