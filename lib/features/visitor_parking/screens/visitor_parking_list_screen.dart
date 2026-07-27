import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/utils/property_access.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../../../widgets/status_chip.dart';
import '../services/visitor_parking_service.dart';

class VisitorParkingListScreen extends ConsumerWidget {
  const VisitorParkingListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authProvider).resident;
    final access = PropertyAccess.fromSession(session: session);
    if (!access.canUseVisitorParking) {
      return const CupertinoPageScaffold(
        navigationBar: CupertinoNavigationBar(middle: Text('Visitor parking')),
        child: SafeArea(
          child: EmptyState(
            title: 'Visitor parking unavailable',
            message:
                'Your building has not enabled visitor parking for this occupancy.',
            icon: CupertinoIcons.car_fill,
          ),
        ),
      );
    }

    final passesAsync = ref.watch(myVisitorPassesProvider);

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Visitor parking'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => context.push('/visitor-parking/new'),
          child: const Icon(CupertinoIcons.add),
        ),
      ),
      child: SafeArea(
        child: passesAsync.when(
          loading: () => const LoadingIndicator(message: 'Loading passes…'),
          error: (e, _) => ErrorState(
            message: e.toString(),
            onRetry: () => ref.invalidate(myVisitorPassesProvider),
          ),
          data: (passes) {
            if (passes.isEmpty) {
              return EmptyState(
                title: 'No visitor passes',
                message:
                    'Create a temporary parking pass for guests visiting your unit.',
                actionLabel: 'Create pass',
                onAction: () => context.push('/visitor-parking/new'),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.lg),
              itemCount: passes.length,
              separatorBuilder: (context, index) =>
                  const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, index) {
                final pass = passes[index];
                return AppCard(
                  onTap: () => context.push('/visitor-parking/${pass.id}'),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: const Icon(
                          CupertinoIcons.car_fill,
                          color: AppColors.accent,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              pass.licensePlate,
                              style: AppTypography.title.copyWith(
                                color: AppColors.textPrimary,
                              ),
                            ),
                            if (pass.slotNumber != null)
                              Text(
                                'Slot ${pass.slotNumber}',
                                style: AppTypography.bodySm.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            if (pass.visitorName != null &&
                                pass.visitorName!.isNotEmpty)
                              Text(
                                pass.visitorName!,
                                style: AppTypography.bodySm.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            Text(
                              formatCountdown(
                                pass.expiresAtLocal.difference(DateTime.now()),
                              ),
                              style: AppTypography.caption.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      StatusChip(status: visitorPassStatusLabel(pass.status)),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
