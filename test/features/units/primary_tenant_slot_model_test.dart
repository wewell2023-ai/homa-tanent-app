import 'package:flutter_test/flutter_test.dart';

import 'package:building_management_app/features/units/models/primary_tenant_slot_model.dart';

void main() {
  test('parses primary tenant slot response and invitation payload', () {
    final slot = PrimaryTenantSlot.fromJson({
      'id': 'slot-1',
      'unit_id': 'unit-1',
      'building_id': 'building-1',
      'slot_state': 'configured',
      'resident_identity_id': 'rid-1',
      'occupancy_start_date': '2026-07-01',
      'occupancy_end_date': '2027-07-01',
      'term_type': 'fixed_term',
      'resident_role': 'tenant',
      'draft_permissions': [
        {'permission': 'community.post', 'granted': false},
        {'permission': 'services.maintenance.create', 'granted': true},
      ],
      'draft_notes': 'Welcome note',
      'recipient_email': 'tenant@example.com',
      'current_occupancy_id': 'occ-1',
      'active_unit_invite_id': 'invite-1',
      'last_accepted_unit_invite_id': 'invite-0',
      'is_editable': true,
      'occupied_at': '2026-07-01T12:00:00Z',
      'vacated_at': null,
      'updated_at': '2026-06-28T12:00:00Z',
      'active_invitation': {
        'id': 'invite-1',
        'status': 'active',
        'plain_token': 'abc123',
        'invite_url': 'https://example.com/join/unit/abc123',
        'expires_at': '2026-07-08T12:00:00Z',
        'invite_role': 'primary_tenant',
        'max_uses': 1,
        'used_count': 0,
        'recipient_email': 'tenant@example.com',
        'delivery_channel': 'link',
      },
      'current_occupancy': {
        'id': 'occ-1',
        'lifecycle_status': 'pending',
        'is_operational': false,
        'start_date': '2026-07-01',
        'end_date': '2027-07-01',
        'occupancy_expiring_in_days': 28,
        'user_id': 'user-1',
        'resident_identity_id': 'rid-1',
        'resident_role': 'tenant',
        'tenant_tier': 'primary',
      },
      'invitation_history': [
        {'id': 'invite-0', 'status': 'accepted', 'plain_token': 'old'},
      ],
    });

    expect(slot.slotState, PrimaryTenantSlotState.configured);
    expect(slot.canEditDraft, isTrue);
    expect(slot.canDeliverInvitation, isFalse);
    expect(slot.recipientEmail, 'tenant@example.com');
    expect(
      slot.activeInvitation?.inviteUrl,
      'https://example.com/join/unit/abc123',
    );
    expect(slot.currentOccupancy?.isOperational, isFalse);
    expect(slot.currentOccupancy?.lifecycleStatus, 'pending');
    expect(slot.currentOccupancy?.occupancyExpiringInDays, 28);
    expect(slot.invitationHistory.length, 1);
  });
}
