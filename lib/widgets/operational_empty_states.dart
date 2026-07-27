import 'package:flutter/cupertino.dart';

import 'empty_state.dart';

/// Contextual empty states — operational copy, not generic "no data".
abstract final class OperationalEmptyStates {
  static Widget maintenance() => const EmptyState(
        title: 'No maintenance requests yet',
        message:
            'When you report an issue, updates and assignments will appear here.',
        icon: CupertinoIcons.wrench,
      );

  static Widget reservations() => const EmptyState(
        title: 'No active reservations yet',
        message: 'Book an amenity to see your upcoming reservations here.',
        icon: CupertinoIcons.calendar,
      );

  static Widget visitorParking() => const EmptyState(
        title: 'No visitor passes yet',
        message: 'Create a pass when guests need parking at your building.',
        icon: CupertinoIcons.car,
      );

  static Widget announcements() => const EmptyState(
        title: 'No announcements right now',
        message: 'Building notices from management will show up here.',
        icon: CupertinoIcons.speaker_2,
      );

  static Widget household() => const EmptyState(
        title: 'No household members yet',
        message: 'Invite family or roommates to share access to your unit.',
        icon: CupertinoIcons.person_2,
      );

  static Widget searchNoResults() => const EmptyState(
        title: 'No matches',
        message: 'Try a different search term or clear filters.',
        icon: CupertinoIcons.search,
      );

  static Widget timeline() => const EmptyState(
        title: 'No activity yet',
        message: 'Updates will appear here as this record changes.',
        icon: CupertinoIcons.clock,
      );
}
