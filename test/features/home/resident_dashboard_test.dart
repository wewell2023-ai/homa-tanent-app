import 'package:flutter_test/flutter_test.dart';

import 'package:building_management_app/features/home/models/resident_dashboard.dart';
import 'package:building_management_app/features/home/utils/dashboard_navigation.dart';
import 'package:building_management_app/routes/route_paths.dart';

void main() {
  group('ResidentDashboard model', () {
    test('parses aggregation contract from API shape', () {
      final dashboard = ResidentDashboard.fromJson({
        'building_id': 'b1',
        'generated_at': '2026-06-02T12:00:00Z',
        'metrics': {
          'unread_notifications': 2,
          'open_maintenance_requests': 1,
          'open_conversations': 3,
          'announcements': 4,
          'verifications_needing_action': 1,
          'open_invoices': 1,
        },
        'sections': {
          'my_home': {
            'count': 1,
            'deep_link': '/units',
            'preview': [
              {
                'id': 'occ-1',
                'title': 'Unit 101',
                'deep_link': '/units/u1/household',
              },
            ],
          },
          'my_requests': {
            'count': 1,
            'deep_link': '/maintenance',
            'preview': [
              {
                'id': 'mr-1',
                'title': 'Leak',
                'deep_link': '/maintenance/mr-1',
              },
            ],
          },
          'messages': {'count': 0, 'deep_link': '/chat', 'preview': []},
          'announcements': {
            'count': 1,
            'deep_link': '/announcements',
            'preview': [
              {
                'id': 'a1',
                'title': 'Notice',
                'deep_link': '/announcements/a1',
                'pinned': true,
                'starts_at': '2026-06-10T09:00:00Z',
              },
            ],
          },
          'upcoming_maintenance': {
            'count': 1,
            'deep_link': '/announcements',
            'preview': [
              {
                'id': 'plan-1',
                'title': 'Elevator PM',
                'subtitle': 'Jun 12, 2026',
                'deep_link': '/announcements',
                'source': 'maintenance_plan',
              },
            ],
          },
          'documents_verification': {
            'count': 1,
            'needs_action_count': 1,
            'deep_link': '/verifications',
            'preview': [],
          },
          'billing_summary': {
            'count': 1,
            'deep_link': '/billing',
            'summary': {'outstanding_balance': 50, 'currency': 'USD'},
            'preview': [],
          },
        },
        'action_center': [
          {
            'id': 'v1',
            'type': 'complete_verification',
            'title': 'Complete verification',
            'deep_link': '/verifications',
            'priority': 'high',
          },
        ],
        'recent_activity': [
          {
            'id': 'n1',
            'source': 'notification',
            'title': 'Update',
            'deep_link': '/notifications',
          },
        ],
      });

      expect(dashboard.metrics.openMaintenanceRequests, 1);
      expect(dashboard.sections.myRequests.preview.first.deepLink,
          '/maintenance/mr-1');
      expect(dashboard.sections.announcements.preview.first.pinned, isTrue);
      expect(
        dashboard.sections.upcomingMaintenance.preview.first.title,
        'Elevator PM',
      );
      expect(dashboard.actionCenter.first.type, 'complete_verification');
      expect(dashboard.recentActivity.first.source, 'notification');
    });
  });

  group('dashboard deep links', () {
    test('known section routes are registered paths', () {
      expect(RoutePaths.maintenance, '/maintenance');
      expect(RoutePaths.myUnit, '/my-unit');
      expect(RoutePaths.announcementsList, '/announcements');
      expect(RoutePaths.verifications, '/verifications');
      expect(RoutePaths.billing, '/billing');
    });

    test('navigateResidentDeepLink is defined for routing helper', () {
      expect(navigateResidentDeepLink, isNotNull);
    });
  });
}
