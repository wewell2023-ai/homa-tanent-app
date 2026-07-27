import 'package:flutter_test/flutter_test.dart';

import 'package:building_management_app/features/auth/utils/property_access.dart';
import 'package:building_management_app/features/onboarding/models/resident_session.dart';

void main() {
  test('property access derives capabilities from session authority', () {
    final session = ResidentSession.fromJson({
      'user': {'id': 'u-1', 'name': 'Resident', 'email': 'resident@example.com'},
      'building_capabilities': {
        'can_manage_property': true,
        'can_manage_household': true,
        'can_use_services': true,
        'can_view_financials': true,
      },
      'occupancies': [
        {
          'unit_id': 'unit-1',
          'unit_number': '101',
          'resident_role': 'tenant',
          'lifecycle_status': 'active',
          'is_operational': true,
          'can_manage_property': true,
          'can_manage_household': true,
          'can_use_building_services': true,
          'can_view_financials': true,
        },
      ],
    });

    final access = PropertyAccess.fromSession(
      session: session,
      unitId: 'unit-1',
    );

    expect(access.canManageProperty, isTrue);
    expect(access.canManageHousehold, isTrue);
    expect(access.canUseGuestSuite, isTrue);
    expect(access.canUseVisitorParking, isTrue);
    expect(access.canCreateMaintenance, isTrue);
    expect(access.canAccessMoveCenter, isTrue);
    expect(access.canViewFinancials, isTrue);
  });
}
