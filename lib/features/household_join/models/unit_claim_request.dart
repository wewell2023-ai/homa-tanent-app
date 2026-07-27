import '../../verifications/models/verification_models.dart';

class UnitClaimRequest {
  const UnitClaimRequest({
    required this.id,
    required this.buildingId,
    required this.unitId,
    required this.userId,
    required this.requestedRole,
    required this.status,
    required this.createdAt,
    this.relationshipType,
    this.proofType,
    this.ownerLivesInUnit,
    this.notes,
    this.reviewNotes,
    this.approvalSource,
    this.approvedAt,
    this.rejectedAt,
    this.proofStatus,
    this.buildingName,
    this.unitNumber,
    this.requesterName,
    this.requesterEmail,
    this.reviewVerification,
  });

  final String id;
  final String buildingId;
  final String unitId;
  final String userId;
  final String requestedRole;
  final String status;
  final String createdAt;
  final String? relationshipType;
  final String? proofType;
  final bool? ownerLivesInUnit;
  final String? notes;
  final String? reviewNotes;
  final String? approvalSource;
  final String? approvedAt;
  final String? rejectedAt;
  final String? proofStatus;
  final String? buildingName;
  final String? unitNumber;
  final String? requesterName;
  final String? requesterEmail;
  final OperationalVerification? reviewVerification;

  bool get isPending => status == 'pending';

  bool get hasProof {
    if (proofStatus != null && proofStatus!.isNotEmpty) {
      return proofStatus!.toLowerCase() == 'provided';
    }
    final verification = reviewVerification;
    return verification != null &&
        (verification.document != null || verification.documents.isNotEmpty);
  }

  String get proofStatusLabel {
    if (proofStatus != null && proofStatus!.isNotEmpty) {
      return switch (proofStatus!.toLowerCase()) {
        'provided' => 'Provided',
        'missing' => 'Missing',
        _ => proofStatus!.replaceAll('_', ' '),
      };
    }
    return hasProof ? 'Provided' : 'Missing';
  }

  String get requestedRoleLabel {
    return switch (requestedRole.toLowerCase()) {
      'owner' => 'Owner',
      'tenant' => 'Tenant',
      'resident' => 'Resident',
      _ => requestedRole.replaceAll('_', ' '),
    };
  }

  String get relationshipLabel {
    final raw = (relationshipType ?? requestedRole).toLowerCase();
    return switch (raw) {
      'owner' => 'Owner',
      'tenant' => 'Tenant',
      'family_member' => 'Family member',
      'roommate' => 'Roommate',
      'caregiver' => 'Caregiver',
      'resident' => 'Resident',
      _ => raw.replaceAll('_', ' '),
    };
  }

  factory UnitClaimRequest.fromJson(Map<String, dynamic> json) {
    final building = json['building'] as Map<String, dynamic>?;
    final unit = json['unit'] as Map<String, dynamic>?;
    final user = json['user'] as Map<String, dynamic>?;
    final metadata = json['metadata'] as Map<String, dynamic>?;
    final reviewVerification =
        json['review_verification'] is Map<String, dynamic>
        ? OperationalVerification.fromJson(
            json['review_verification'] as Map<String, dynamic>,
          )
        : null;

    return UnitClaimRequest(
      id: json['id']?.toString() ?? '',
      buildingId: json['building_id']?.toString() ?? '',
      unitId: json['unit_id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      requestedRole: json['requested_role']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      createdAt: json['created_at']?.toString() ?? '',
      relationshipType: json['relationship_type']?.toString(),
      proofType: json['proof_type']?.toString(),
      ownerLivesInUnit:
          json['owner_lives_in_unit'] as bool? ??
          metadata?['owner_lives_in_unit'] as bool?,
      notes: json['notes']?.toString(),
      reviewNotes: json['review_notes']?.toString(),
      approvalSource: json['approval_source']?.toString(),
      approvedAt: json['approved_at']?.toString(),
      rejectedAt: json['rejected_at']?.toString(),
      proofStatus: json['proof_status']?.toString(),
      buildingName: building?['name']?.toString(),
      unitNumber: unit?['unit_number']?.toString(),
      requesterName: user?['name']?.toString(),
      requesterEmail: user?['email']?.toString(),
      reviewVerification: reviewVerification,
    );
  }
}
