import 'package:flutter/cupertino.dart';

import 'guest_suite_sections.dart';

/// Legacy wrapper kept for existing imports on Home and My Unit screens.
class UpcomingGuestStayCard extends StatelessWidget {
  const UpcomingGuestStayCard({super.key, this.title = 'Upcoming Guest Stay'});

  final String title;

  @override
  Widget build(BuildContext context) {
    return const GuestSuiteHomeCard();
  }
}
