import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../resident_assistant/screens/resident_assistant_screen.dart';
import '../analytics/staff_analytics.dart';

const staffBuildingOsPrompts = [
  'Which assets need attention?',
  'Show critical assets',
  'Which warranties expire soon?',
  'Which assets missed PM?',
  'Which parts are low in stock?',
  'What is out of stock?',
  'Show inventory value',
  'Explain asset health for our highest-risk asset',
  'What should I work on first today?',
  'Show overdue inspections',
  'Show overdue work orders',
];

/// Reuses Building OS chat APIs with staff-focused quick prompts.
class StaffBuildingOsScreen extends ConsumerStatefulWidget {
  const StaffBuildingOsScreen({super.key});

  @override
  ConsumerState<StaffBuildingOsScreen> createState() => _StaffBuildingOsScreenState();
}

class _StaffBuildingOsScreenState extends ConsumerState<StaffBuildingOsScreen> {
  @override
  void initState() {
    super.initState();
    StaffAnalytics.buildingOsOpened();
  }

  @override
  Widget build(BuildContext context) {
    return const CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(middle: Text('Building OS')),
      child: ResidentAssistantScreen(
        embedded: true,
        suggestedPrompts: staffBuildingOsPrompts,
        showIntro: false,
      ),
    );
  }
}
