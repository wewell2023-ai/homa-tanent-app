import 'package:flutter_test/flutter_test.dart';

import 'package:building_management_app/features/home/models/resident_dashboard.dart';
import 'package:building_management_app/features/home/utils/home_announcement_selection.dart';

void main() {
  group('featuredAnnouncementRows', () {
    test('returns pinned announcements first, up to three', () {
      final rows = [
        const DashboardPreviewRow(
          id: '1',
          title: 'Pinned A',
          pinned: true,
        ),
        const DashboardPreviewRow(
          id: '2',
          title: 'Regular',
        ),
        const DashboardPreviewRow(
          id: '3',
          title: 'Pinned B',
          pinned: true,
        ),
        const DashboardPreviewRow(
          id: '4',
          title: 'Pinned C',
          pinned: true,
        ),
        const DashboardPreviewRow(
          id: '5',
          title: 'Pinned D',
          pinned: true,
        ),
      ];

      final featured = featuredAnnouncementRows(rows);

      expect(featured, hasLength(3));
      expect(featured.every((row) => row.pinned), isTrue);
    });

    test('sorts by starts_at when none are pinned', () {
      final rows = [
        const DashboardPreviewRow(
          id: '1',
          title: 'Later',
          startsAt: '2026-12-01T09:00:00Z',
        ),
        const DashboardPreviewRow(
          id: '2',
          title: 'Soonest',
          startsAt: '2026-06-10T09:00:00Z',
        ),
        const DashboardPreviewRow(
          id: '3',
          title: 'Middle',
          startsAt: '2026-08-01T09:00:00Z',
        ),
        const DashboardPreviewRow(
          id: '4',
          title: 'Fourth',
          startsAt: '2026-09-01T09:00:00Z',
        ),
      ];

      final featured = featuredAnnouncementRows(rows);

      expect(featured, hasLength(3));
      expect(featured.map((row) => row.title).toList(), [
        'Soonest',
        'Middle',
        'Fourth',
      ]);
    });
  });
}
