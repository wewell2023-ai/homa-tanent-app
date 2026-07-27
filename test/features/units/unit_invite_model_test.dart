import 'package:flutter_test/flutter_test.dart';

import 'package:building_management_app/features/units/services/household_service.dart';

void main() {
  group('UnitInvite.fromJson', () {
    test('parses primary tenant draft fields from frozen contract payload', () {
      final invite = UnitInvite.fromJson({
        'id': 'invite-1',
        'unit_id': 'unit-1',
        'invite_role': 'primary_tenant',
        'status': 'accepted',
        'expires_at': '2026-06-30T18:00:00+00:00',
        'max_uses': 1,
        'used_count': 0,
        'occupancy_start_date': '2026-07-01',
        'occupancy_end_date': '2027-06-30',
        'term_type': 'fixed_term',
        'invitation_notes': 'Welcome aboard',
        'recipient_email': 'tenant@example.com',
        'resident_role': 'tenant',
        'tenant_tier': 'primary',
      });

      expect(invite.id, 'invite-1');
      expect(invite.unitId, 'unit-1');
      expect(invite.inviteRole, 'primary_tenant');
      expect(invite.status, 'accepted');
      expect(invite.expiresAt, '2026-06-30T18:00:00+00:00');
      expect(invite.occupancyStartDate, '2026-07-01');
      expect(invite.occupancyEndDate, '2027-06-30');
      expect(invite.termType, 'fixed_term');
      expect(invite.invitationNotes, 'Welcome aboard');
      expect(invite.recipientEmail, 'tenant@example.com');
      expect(invite.residentRole, 'tenant');
      expect(invite.tenantTier, 'primary');
    });
  });
}
