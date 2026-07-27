import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design_system/design_system.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../../../widgets/status_chip.dart';
import '../services/parking_assignment_service.dart';

final myParkingAssignmentsProvider = FutureProvider.autoDispose((ref) async {
  return ref.read(parkingAssignmentServiceProvider).listMyStalls();
});

class MyParkingScreen extends ConsumerWidget {
  const MyParkingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assignmentsAsync = ref.watch(myParkingAssignmentsProvider);

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('My parking'),
      ),
      child: SafeArea(
        child: assignmentsAsync.when(
          loading: () => const LoadingIndicator(message: 'Loading parking stalls…'),
          error: (e, _) => ErrorState(
            message: e.toString(),
            onRetry: () => ref.invalidate(myParkingAssignmentsProvider),
          ),
          data: (rows) {
            if (rows.isEmpty) {
              return const EmptyState(
                title: 'No parking assignments',
                message:
                    'You do not have active parking ownership or rental assignments yet.',
                icon: CupertinoIcons.car_detailed,
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.lg),
              itemCount: rows.length,
              separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, index) {
                final row = rows[index];
                return AppCard(
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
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
                              row.stallNumber ?? 'Unknown stall',
                              style: AppTypography.title.copyWith(
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              'Type: ${row.assignmentType}',
                              style: AppTypography.bodySm.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            if (row.unitNumber != null)
                              Text(
                                'Unit ${row.unitNumber}',
                                style: AppTypography.bodySm.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                          ],
                        ),
                      ),
                      StatusChip(
                        status: row.isActive ? 'Active' : 'Released',
                      ),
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
