import 'package:flutter_test/flutter_test.dart';

import 'package:building_management_app/routes/route_paths.dart';

void main() {
  group('resident navigation routes', () {
    test('profile and units chain are registered paths', () {
      expect(RoutePaths.profile, '/profile');
      expect(RoutePaths.units, '/units');
      expect(RoutePaths.household, '/units/:unitId/household');
      expect(
        RoutePaths.primaryTenantSlot,
        '/units/:unitId/primary-tenant-slot',
      );
      expect(
        RoutePaths.primaryTenantSlotPath('u1'),
        '/units/u1/primary-tenant-slot',
      );
    });

    test('announcements list and detail helpers', () {
      expect(RoutePaths.announcementsList, '/announcements');
      expect(RoutePaths.announcementDetailPath('abc'), '/announcements/abc');
    });

    test('conversation detail helper', () {
      expect(RoutePaths.conversationDetail('xyz'), '/conversations/xyz');
    });

    test('communications and billing routes exist', () {
      expect(RoutePaths.notifications, '/notifications');
      expect(RoutePaths.billing, '/billing');
      expect(RoutePaths.verifications, '/verifications');
      expect(RoutePaths.assistant, '/assistant');
    });
  });
}
