import 'package:flutter_test/flutter_test.dart';

import 'package:building_management_app/features/units/models/household_permission_model.dart';
import 'package:building_management_app/routes/route_paths.dart';

void main() {
  group('household permission catalog', () {
    test('contains the expected UI groups', () {
      expect(
        householdPermissionCatalog.map((group) => group.title).toList(),
        containsAll([
          'Building Services',
          'Community',
          'Household',
          'Documents',
        ]),
      );
      expect(
        householdPermissionCatalog
            .firstWhere((group) => group.title == 'Building Services')
            .entries
            .map((entry) => entry.key)
            .toList(),
        contains('services.amenities.reserve'),
      );
    });

    test('route helper builds member permissions path', () {
      expect(
        RoutePaths.householdMemberPermissionsPath(
          unitId: 'unit-1',
          memberId: 'user-1',
        ),
        '/units/unit-1/household/members/user-1/permissions',
      );
    });
  });
}
