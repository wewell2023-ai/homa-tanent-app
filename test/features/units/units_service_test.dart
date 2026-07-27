import 'package:flutter_test/flutter_test.dart';

import 'package:building_management_app/features/units/services/units_service.dart';

void main() {
  test('flattens nested unit resource values used by My Unit', () {
    final normalized = normalizeUnitOccupancy({
      'unit_id': 'unit-1001',
      'unit_number': '1001',
      'buzzer_code': null,
      'parking_stalls': const [],
      'storage_lockers': const [],
      'unit': {
        'id': 'unit-1001',
        'unit_number': '1001',
        'buzzer_code': '4577',
        'parking_stalls': [
          {'stall_number': '115'},
        ],
        'storage_lockers': [
          {'locker_number': '108'},
        ],
      },
    });

    expect(normalized['buzzer_code'], '4577');
    expect(normalized['parking_stalls'], [
      {'stall_number': '115'},
    ]);
    expect(normalized['storage_lockers'], [
      {'locker_number': '108'},
    ]);
  });

  test('does not overwrite populated top-level values', () {
    final normalized = normalizeUnitOccupancy({
      'buzzer_code': '9999',
      'parking_stalls': [
        {'stall_number': '200'},
      ],
      'storage_lockers': [
        {'locker_number': '201'},
      ],
      'unit': {
        'buzzer_code': '4577',
        'parking_stalls': [
          {'stall_number': '115'},
        ],
        'storage_lockers': [
          {'locker_number': '108'},
        ],
      },
    });

    expect(normalized['buzzer_code'], '9999');
    expect(normalized['parking_stalls'], [
      {'stall_number': '200'},
    ]);
    expect(normalized['storage_lockers'], [
      {'locker_number': '201'},
    ]);
  });
}
