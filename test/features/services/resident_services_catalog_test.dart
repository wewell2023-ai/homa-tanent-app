import 'package:flutter_test/flutter_test.dart';

import 'package:building_management_app/features/services/models/resident_services_catalog.dart';

void main() {
  test('ResidentServicesCatalog parses building and unit groups', () {
    final catalog = ResidentServicesCatalog.fromJson({
      'building_id': 'b1',
      'unit_id': 'u1',
      'building': [
        {
          'id': 'amenities',
          'scope': 'building',
          'label': 'Amenities',
          'subtitle': 'Book shared spaces',
          'deep_link': '/amenities',
          'capability': 'reservations.create',
        },
      ],
      'unit': [
        {
          'id': 'maintenance',
          'scope': 'unit',
          'label': 'Maintenance',
          'subtitle': 'Report issues',
          'deep_link': '/maintenance',
          'capability': 'maintenance.create',
        },
      ],
    });

    expect(catalog.buildingId, 'b1');
    expect(catalog.unitId, 'u1');
    expect(catalog.building, hasLength(1));
    expect(catalog.unit.first.id, 'maintenance');
  });
}
