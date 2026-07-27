import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api/dio_provider.dart';
import '../models/unit_invite_public_preview.dart';

final householdServiceProvider = Provider<HouseholdService>((ref) {
  return HouseholdService(ref.watch(dioProvider));
});

class HouseholdMember {
  const HouseholdMember({
    required this.id,
    required this.userId,
    required this.unitId,
    required this.role,
    required this.isHouseholdManager,
    required this.householdMemberRole,
    required this.status,
    this.residentRole,
    this.lifecycleStatus,
    this.isOperational,
    this.occupancyStartDate,
    this.occupancyEndDate,
    this.occupancyExpiringInDays,
    this.termType,
    this.residentIdentityId,
    this.userName,
    this.userEmail,
    this.avatarUrl,
    this.relationshipType,
    this.permissionKeys = const [],
    this.parkingLabels = const [],
    this.vehicleLabels = const [],
    this.storageLabels = const [],
    this.moveInDate,
  });

  final String id;
  final String userId;
  final String unitId;
  final String role;
  final bool isHouseholdManager;
  final String householdMemberRole;
  final String status;
  final String? residentRole;
  final String? lifecycleStatus;
  final bool? isOperational;
  final String? occupancyStartDate;
  final String? occupancyEndDate;
  final int? occupancyExpiringInDays;
  final String? termType;
  final String? residentIdentityId;
  final String? userName;
  final String? userEmail;
  final String? avatarUrl;
  final String? relationshipType;
  final List<String> permissionKeys;
  final List<String> parkingLabels;
  final List<String> vehicleLabels;
  final List<String> storageLabels;
  final String? moveInDate;

  String get roleLabel =>
      isHouseholdManager ? 'Household Manager' : 'Household Member';

  String get lifecycleLabel {
    final lifecycle = lifecycleStatus ?? status;
    return switch (lifecycle) {
      'pending' => 'Pending',
      'active' => 'Active',
      'moving_out' => 'Moving out',
      'expired' => 'Expired',
      'ended' => 'Ended',
      '' => 'Unknown',
      _ => lifecycle.replaceAll('_', ' '),
    };
  }

  String? get lifecycleDetails {
    if (occupancyStartDate == null && occupancyEndDate == null) {
      return null;
    }
    final parts = <String>[];
    if (occupancyStartDate != null) {
      parts.add('Starts ${occupancyStartDate!}');
    }
    if (occupancyEndDate != null) {
      parts.add('Ends ${occupancyEndDate!}');
    }
    return parts.join(' • ');
  }

  factory HouseholdMember.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>?;
    final permissions = json['permissions'];
    final parkingStalls = json['parking_stalls'];
    final vehicles = json['vehicles'];
    final storageLockers = json['storage_lockers'];
    final isManager =
        (json['is_household_manager'] as bool?) ??
        (json['household_member_role'] == 'manager');
    return HouseholdMember(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      unitId: json['unit_id']?.toString() ?? '',
      role: json['role'] as String? ?? '',
      isHouseholdManager: isManager,
      householdMemberRole:
          json['household_member_role'] as String? ??
          (isManager ? 'manager' : 'member'),
      status: json['status'] as String? ?? '',
      residentRole:
          json['resident_role'] as String? ??
          json['occupancy_status'] as String?,
      lifecycleStatus:
          json['lifecycle_status'] as String? ?? json['status'] as String?,
      isOperational: json['is_operational'] as bool?,
      occupancyStartDate:
          json['occupancy_start_date'] as String? ??
          json['start_date'] as String?,
      occupancyEndDate:
          json['occupancy_end_date'] as String? ?? json['end_date'] as String?,
      occupancyExpiringInDays: (json['occupancy_expiring_in_days'] as num?)
          ?.toInt(),
      termType:
          json['term_type'] as String? ?? json['occupancy_type'] as String?,
      residentIdentityId: json['resident_identity_id'] as String?,
      userName: user?['name'] as String?,
      userEmail: user?['email'] as String?,
      avatarUrl: user?['avatar'] as String?,
      relationshipType:
          json['relationship_type'] as String? ??
          json['relationship'] as String? ??
          json['resident_relationship'] as String? ??
          json['household_relationship'] as String?,
      permissionKeys: _parseStringList(permissions),
      parkingLabels: _parseEntityLabels(parkingStalls, const [
        'stall_number',
        'stall_label',
        'label',
        'parking_slot_number',
      ]),
      vehicleLabels: _parseEntityLabels(vehicles, const [
        'plate',
        'license_plate',
        'make',
        'model',
        'label',
      ]),
      storageLabels: _parseEntityLabels(storageLockers, const [
        'locker_number',
        'locker_label',
        'label',
        'storage_number',
      ]),
      moveInDate:
          json['move_in_date'] as String? ??
          json['occupancy_start_date'] as String? ??
          json['start_date'] as String?,
    );
  }
}

List<String> _parseStringList(dynamic raw) {
  if (raw is! Iterable) return const [];
  return raw
      .map((item) {
        if (item is String) return item;
        if (item is Map) {
          final map = Map<String, dynamic>.from(item);
          final value = map['permission'] ?? map['key'] ?? map['label'];
          return value?.toString();
        }
        return item?.toString();
      })
      .whereType<String>()
      .where((item) => item.trim().isNotEmpty)
      .toList();
}

List<String> _parseEntityLabels(dynamic raw, List<String> keys) {
  if (raw is! Iterable) return const [];
  return raw
      .map((item) {
        if (item is String) return item;
        if (item is! Map) return null;
        final map = Map<String, dynamic>.from(item);
        for (final key in keys) {
          final value = map[key]?.toString();
          if (value != null && value.isNotEmpty) return value;
        }
        return null;
      })
      .whereType<String>()
      .where((item) => item.trim().isNotEmpty)
      .toList();
}

class UnitInvite {
  const UnitInvite({
    required this.id,
    required this.unitId,
    required this.inviteRole,
    required this.status,
    required this.expiresAt,
    required this.maxUses,
    required this.usedCount,
    this.plainToken,
    this.inviteUrl,
    this.unitNumber,
    this.occupancyStartDate,
    this.occupancyEndDate,
    this.termType,
    this.invitationNotes,
    this.invitationLifecycleStatus,
    this.recipientEmail,
    this.residentRole,
    this.tenantTier,
  });

  final String id;
  final String unitId;
  final String inviteRole;
  final String status;
  final String? expiresAt;
  final int maxUses;
  final int usedCount;
  final String? plainToken;
  final String? inviteUrl;
  final String? unitNumber;
  final String? occupancyStartDate;
  final String? occupancyEndDate;
  final String? termType;
  final String? invitationNotes;
  final String? invitationLifecycleStatus;
  final String? recipientEmail;
  final String? residentRole;
  final String? tenantTier;

  factory UnitInvite.fromJson(Map<String, dynamic> json) {
    final unit = json['unit'] as Map<String, dynamic>?;
    final unitNumber = unit?['unit_number'] as String?;
    return UnitInvite(
      id: json['id']?.toString() ?? '',
      unitId: json['unit_id']?.toString() ?? '',
      inviteRole: json['invite_role'] as String? ?? '',
      status: json['status'] as String? ?? '',
      expiresAt: json['expires_at'] as String?,
      maxUses: json['max_uses'] as int? ?? 1,
      usedCount: json['used_count'] as int? ?? 0,
      plainToken: json['plain_token'] as String?,
      inviteUrl: json['invite_url'] as String?,
      unitNumber: unitNumber,
      occupancyStartDate:
          json['occupancy_start_date'] as String? ??
          json['start_date'] as String?,
      occupancyEndDate:
          json['occupancy_end_date'] as String? ?? json['end_date'] as String?,
      termType:
          json['term_type'] as String? ?? json['occupancy_type'] as String?,
      invitationNotes:
          json['invitation_notes'] as String? ?? json['draft_notes'] as String?,
      invitationLifecycleStatus: json['invitation_lifecycle_status'] as String?,
      recipientEmail: json['recipient_email'] as String?,
      residentRole: json['resident_role'] as String?,
      tenantTier: json['tenant_tier'] as String?,
    );
  }
}

class HouseholdService {
  HouseholdService(this._dio);

  final Dio _dio;

  Future<List<HouseholdMember>> listMembers(String unitId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/units/$unitId/household/members',
    );
    final data = response.data?['data'];
    if (data is List) {
      return data
          .cast<Map<String, dynamic>>()
          .map(HouseholdMember.fromJson)
          .toList();
    }
    return const [];
  }

  Future<List<UnitInvite>> listMyInvites() async {
    final response = await _dio.get<Map<String, dynamic>>('/unit-invites/my');
    final data = response.data?['data'];
    if (data is List) {
      return data
          .cast<Map<String, dynamic>>()
          .map(UnitInvite.fromJson)
          .toList();
    }
    return const [];
  }

  Future<UnitInvite> createInvite({
    required String unitId,
    required String inviteRole,
    String? email,
    String? phone,
    String? occupancyStartDate,
    String? occupancyEndDate,
    List<String> permissionKeys = const [],
    int? expiresInDays,
  }) async {
    final payload = <String, dynamic>{
      'unit_id': unitId,
      'invite_role': inviteRole,
      if (email != null && email.isNotEmpty) 'email': email,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
      if (occupancyStartDate != null && occupancyStartDate.isNotEmpty)
        'occupancy_start_date': occupancyStartDate,
      if (occupancyEndDate != null && occupancyEndDate.isNotEmpty)
        'occupancy_end_date': occupancyEndDate,
      if (permissionKeys.isNotEmpty)
        'permissions': permissionKeys
            .map((permission) => {'permission': permission, 'granted': true})
            .toList(),
    };
    if (expiresInDays != null) {
      payload['expires_in_days'] = expiresInDays;
    }

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/unit-invites',
        data: payload,
      );
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return UnitInvite.fromJson(data);
      }
      throw const FormatException('Invalid invite response');
    } on DioException catch (error) {
      throw mapDioException(error);
    }
  }

  Future<void> revokeInvite(String inviteId) async {
    await _dio.post<void>('/unit-invites/$inviteId/revoke');
  }

  Future<void> revokeMember(String unitId, String userId) async {
    await _dio.post<void>('/units/$unitId/household/members/$userId/revoke');
  }

  Future<void> leaveHousehold(String unitId) async {
    await _dio.post<void>('/units/$unitId/household/leave');
  }

  Future<void> assignHouseholdManager({
    required String unitId,
    required String userId,
  }) async {
    await _dio.post<void>(
      '/units/$unitId/household/assign-manager',
      data: {'user_id': int.tryParse(userId) ?? userId},
    );
  }

  Future<void> changeMemberRole({
    required String unitId,
    required String userId,
    required String role,
  }) async {
    await _dio.patch<void>(
      '/units/$unitId/household/members/$userId/role',
      data: {'role': role},
    );
  }

  Future<void> updateMemberPermissions({
    required String unitId,
    required String userId,
    required List<String> permissions,
  }) async {
    await _dio.patch<void>(
      '/units/$unitId/household/members/$userId/permissions',
      data: {
        'permissions': permissions
            .map((permission) => {'permission': permission, 'granted': true})
            .toList(),
      },
    );
  }

  Future<void> transferOwnership({
    required String unitId,
    required String userId,
  }) async {
    await _dio.post<void>(
      '/units/$unitId/household/transfer-ownership',
      data: {'user_id': int.tryParse(userId) ?? userId},
    );
  }

  Future<List<Map<String, dynamic>>> listHouseholdHistory(String unitId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/units/$unitId/household/history',
    );
    final data = response.data?['data'];
    if (data is List) {
      return data.cast<Map<String, dynamic>>();
    }
    return const [];
  }

  Future<UnitInvitePublicPreview> previewInvitePublic(String token) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/unit-invites/public/preview/$token',
    );
    final data = response.data?['data'];
    if (data is Map<String, dynamic>) {
      return UnitInvitePublicPreview.fromJson(data);
    }
    throw const FormatException('Invalid public invite preview');
  }

  Future<UnitInvite> previewInvite(String token) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/unit-invites/preview/$token',
    );
    final data = response.data?['data'];
    if (data is Map<String, dynamic>) {
      return UnitInvite.fromJson(data);
    }
    throw const FormatException('Invalid invite preview');
  }

  Future<UnitInvite> acceptInvite(String token) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/unit-invites/accept',
      data: {'token': token},
    );
    final invite = response.data?['invite'];
    if (invite is Map<String, dynamic>) {
      return UnitInvite.fromJson(invite);
    }
    throw const FormatException('Invalid accept response');
  }
}
