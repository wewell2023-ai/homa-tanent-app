import 'package:flutter/cupertino.dart';

/// Product-facing labels for backend invite roles (`UnitInviteRole`).
abstract final class HouseholdInviteRoles {
  static const ownerMember = 'owner_member';
  static const tenantMember = 'tenant_member';
  static const resident = 'resident';
  static const guest = 'guest';

  /// Property owner may invite at these roles.
  static const Map<String, String> propertyOwnerInviteLabels = {
    ownerMember: 'Property Owner',
    tenantMember: 'Tenant',
    resident: 'Household Member',
  };

  /// Household manager may invite household members (backend roles).
  static const Map<String, String> managerInviteLabels = {
    tenantMember: 'Tenant',
    resident: 'Household Member',
  };

  static String labelFor(String inviteRole) {
    return switch (inviteRole) {
      ownerMember => 'Property Owner',
      tenantMember => 'Tenant',
      resident => 'Household Member',
      guest => 'Household Member',
      _ => inviteRole.replaceAll('_', ' '),
    };
  }

  static String productRoleForInvite(String inviteRole) {
    return switch (inviteRole) {
      ownerMember => 'Property Owner',
      tenantMember => 'Tenant',
      resident => 'Household Member',
      guest => 'Household Member',
      _ => 'Household Member',
    };
  }

  static Map<String, Widget> segmentChildren(Map<String, String> labels) {
    return labels.map((value, label) => MapEntry(value, Text(label)));
  }

  static const singleUseInvitationLabel =
      'Single invitation — share link or show QR code';

  static const singleUseInvitationManagerLabel = 'Single-use';
}
