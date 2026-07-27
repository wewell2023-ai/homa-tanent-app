import 'package:flutter_test/flutter_test.dart';

import 'package:building_management_app/features/onboarding/models/resident_session.dart';

void main() {
  test('parses occupancy lifecycle fields from /auth/me', () {
    final occupancy = UnitOccupancy.fromJson({
      'unit_id': 'unit-1',
      'unit_number': '101',
      'resident_role': 'tenant',
      'lifecycle_status': 'active',
      'is_operational': true,
      'occupancy_start_date': '2026-07-01',
      'occupancy_end_date': '2027-07-01',
      'occupancy_expiring_in_days': 28,
      'term_type': 'fixed_term',
      'resident_identity_id': 'resident-1',
      'current_property_owner': {'id': 'owner-1', 'name': 'Owner'},
      'current_household_manager': {'id': 'manager-1', 'name': 'Manager'},
      'building_capabilities': {
        'can_manage_property': true,
        'can_manage_household': true,
        'can_use_services': true,
        'can_view_financials': false,
      },
    });

    expect(occupancy.residentRole, 'tenant');
    expect(occupancy.lifecycleStatus, 'active');
    expect(occupancy.isOperational, isTrue);
    expect(occupancy.occupancyStartDate, '2026-07-01');
    expect(occupancy.occupancyEndDate, '2027-07-01');
    expect(occupancy.occupancyExpiringInDays, 28);
    expect(occupancy.termType, 'fixed_term');
    expect(occupancy.residentIdentityId, 'resident-1');
  });
}
