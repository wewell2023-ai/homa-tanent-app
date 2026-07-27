import 'package:flutter_test/flutter_test.dart';

import 'package:building_management_app/features/units/utils/unit_invite_error_mapper.dart';
import 'package:building_management_app/models/api_error.dart';

void main() {
  group('tenant invite replacement error mapping', () {
    test('maps validation responses to a friendly message', () {
      final error = ApiError.fromResponse(
        statusCode: 422,
        data: {
          'message': 'The given data was invalid.',
          'errors': {
            'occupancy_start_date': [
              'This unit already has an active resident. The new tenant start date must be after the current occupancy ends, or a manager must approve an early replacement.',
            ],
          },
        },
      );

      expect(isTenantReplacementInviteError(error), isTrue);
      expect(tenantInviteErrorMessage(error), tenantReplacementInviteMessage);
    });

    test('maps plain message responses to a friendly message', () {
      final error = ApiError.fromResponse(
        statusCode: 422,
        data: {
          'message':
              'This unit already has an active resident. The new tenant start date must be after the current occupancy ends, or a manager must approve an early replacement.',
        },
      );

      expect(isTenantReplacementInviteError(error), isTrue);
      expect(tenantInviteErrorMessage(error), tenantReplacementInviteMessage);
    });

    test('does not remap unrelated API errors', () {
      final error = ApiError.fromResponse(
        statusCode: 422,
        data: {
          'message': 'The given data was invalid.',
          'errors': {
            'email': ['The email field is required.'],
          },
        },
      );

      expect(isTenantReplacementInviteError(error), isFalse);
      expect(tenantInviteErrorMessage(error), 'The given data was invalid.');
    });
  });
}
