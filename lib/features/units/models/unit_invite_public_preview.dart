class UnitInvitePublicPreview {
  const UnitInvitePublicPreview({
    required this.building,
    required this.unit,
    required this.invitation,
    required this.invitedBy,
    required this.flags,
  });

  final UnitInvitePreviewBuilding building;
  final UnitInvitePreviewUnit unit;
  final UnitInvitePreviewInvitation invitation;
  final UnitInvitePreviewInvitedBy invitedBy;
  final UnitInvitePreviewFlags flags;

  factory UnitInvitePublicPreview.fromJson(Map<String, dynamic> json) {
    return UnitInvitePublicPreview(
      building: UnitInvitePreviewBuilding.fromJson(
        json['building'] as Map<String, dynamic>? ?? const {},
      ),
      unit: UnitInvitePreviewUnit.fromJson(
        json['unit'] as Map<String, dynamic>? ?? const {},
      ),
      invitation: UnitInvitePreviewInvitation.fromJson(
        json['invitation'] as Map<String, dynamic>? ?? const {},
      ),
      invitedBy: UnitInvitePreviewInvitedBy.fromJson(
        json['invited_by'] as Map<String, dynamic>? ?? const {},
      ),
      flags: UnitInvitePreviewFlags.fromJson(
        json['flags'] as Map<String, dynamic>? ?? const {},
      ),
    );
  }
}

class UnitInvitePreviewBuilding {
  const UnitInvitePreviewBuilding({
    this.id,
    this.name,
    this.address,
    this.photo,
  });

  final String? id;
  final String? name;
  final String? address;
  final String? photo;

  factory UnitInvitePreviewBuilding.fromJson(Map<String, dynamic> json) {
    return UnitInvitePreviewBuilding(
      id: json['id']?.toString(),
      name: json['name'] as String?,
      address: json['address'] as String?,
      photo: json['photo'] as String?,
    );
  }
}

class UnitInvitePreviewUnit {
  const UnitInvitePreviewUnit({
    this.number,
    this.floor,
  });

  final String? number;
  final String? floor;

  factory UnitInvitePreviewUnit.fromJson(Map<String, dynamic> json) {
    return UnitInvitePreviewUnit(
      number: json['number']?.toString(),
      floor: json['floor']?.toString(),
    );
  }
}

class UnitInvitePreviewInvitation {
  const UnitInvitePreviewInvitation({
    required this.role,
    required this.status,
    this.expiresAt,
  });

  final String role;
  final String status;
  final String? expiresAt;

  factory UnitInvitePreviewInvitation.fromJson(Map<String, dynamic> json) {
    return UnitInvitePreviewInvitation(
      role: json['role'] as String? ?? '',
      status: json['status'] as String? ?? '',
      expiresAt: json['expires_at'] as String?,
    );
  }
}

class UnitInvitePreviewInvitedBy {
  const UnitInvitePreviewInvitedBy({this.name});

  final String? name;

  factory UnitInvitePreviewInvitedBy.fromJson(Map<String, dynamic> json) {
    return UnitInvitePreviewInvitedBy(name: json['name'] as String?);
  }
}

class UnitInvitePreviewFlags {
  const UnitInvitePreviewFlags({
    required this.expired,
    required this.revoked,
    required this.exhausted,
    required this.used,
    required this.usable,
  });

  final bool expired;
  final bool revoked;
  final bool exhausted;
  final bool used;
  final bool usable;

  factory UnitInvitePreviewFlags.fromJson(Map<String, dynamic> json) {
    return UnitInvitePreviewFlags(
      expired: json['expired'] as bool? ?? false,
      revoked: json['revoked'] as bool? ?? false,
      exhausted: json['exhausted'] as bool? ?? false,
      used: json['used'] as bool? ?? false,
      usable: json['usable'] as bool? ?? false,
    );
  }
}

enum UnitInviteInvalidReason {
  expired,
  revoked,
  used,
  exhausted,
  notFound,
}

UnitInviteInvalidReason? invalidReasonForPreview(UnitInvitePublicPreview preview) {
  if (preview.flags.usable) return null;
  if (preview.flags.used) return UnitInviteInvalidReason.used;
  if (preview.flags.revoked) return UnitInviteInvalidReason.revoked;
  if (preview.flags.expired) return UnitInviteInvalidReason.expired;
  if (preview.flags.exhausted) return UnitInviteInvalidReason.exhausted;
  return UnitInviteInvalidReason.expired;
}
