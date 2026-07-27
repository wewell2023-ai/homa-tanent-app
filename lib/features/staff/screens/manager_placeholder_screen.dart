import 'package:flutter/cupertino.dart';

import '../../../design_system/design_system.dart';
import '../widgets/role_switcher.dart';

/// Manager mobile navigation is unchanged in S9.1 — placeholder until dedicated manager shell ships.
class ManagerPlaceholderScreen extends StatelessWidget {
  const ManagerPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('Manager')),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const RoleSwitcher(),
              const SizedBox(height: AppSpacing.lg),
              Text('Manager mode', style: AppTypography.title),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'The dedicated manager mobile experience is not part of S9.1. '
                'Use the manager web console, or switch to Staff or Resident mode.',
                style: AppTypography.body.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
