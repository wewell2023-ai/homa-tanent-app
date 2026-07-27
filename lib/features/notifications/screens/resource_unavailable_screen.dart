import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/empty_state.dart';

class ResourceUnavailableScreen extends StatelessWidget {
  const ResourceUnavailableScreen({
    super.key,
    this.path,
    this.reason,
  });

  final String? path;
  final String? reason;

  @override
  Widget build(BuildContext context) {
    final message = switch (reason) {
      'visitor_pass_unavailable' =>
        'This visitor parking pass is no longer available.',
      'announcement_not_found' => 'This announcement may have been removed.',
      'maintenance_not_found' => 'This maintenance request could not be found.',
      'reservation_not_found' => 'This reservation is no longer available.',
      _ => 'This item is no longer available.',
    };

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Unavailable'),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              EmptyState(
                title: 'Nothing to show',
                message: message,
                icon: CupertinoIcons.exclamationmark_circle,
              ),
              const Spacer(),
              AppButton(
                label: 'Back to alerts',
                onPressed: () => context.go('/notifications'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
