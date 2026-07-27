import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../core/theme.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/empty_state.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/utils/property_access.dart';

class UnitsScreen extends ConsumerWidget {
  const UnitsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authProvider).resident;
    final occupancies = session?.occupancies ?? [];

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('Units')),
      child: SafeArea(
        child: occupancies.isEmpty
            ? EmptyState(
                title: 'No units claimed',
                message: 'Claim your unit after joining a building.',
                icon: FontAwesomeIcons.doorOpen,
                actionLabel: 'Request access to a unit',
                onAction: () => context.push(RoutePaths.requestAccessToUnit),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(AppSpacing.md),
                itemCount: occupancies.length,
                itemBuilder: (context, index) {
                  final occupancy = occupancies[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: () =>
                          context.push('/units/${occupancy.unitId}/household'),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Unit ${occupancy.unitNumber ?? occupancy.unitId}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    '${occupancy.buildingName ?? 'Building'} · ${PropertyAccess.fromSession(session: session, unitId: occupancy.unitId).productRoleLabel}',
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 13,
                                    ),
                                  ),
                                  if (occupancy.parkingSlotNumber != null ||
                                      occupancy.buzzerCode != null) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      [
                                        if (occupancy.parkingSlotNumber != null)
                                          'Parking ${occupancy.parkingSlotNumber}',
                                        if (occupancy.buzzerCode != null)
                                          'Buzzer ${occupancy.buzzerCode}',
                                      ].join(' · '),
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const Icon(
                              CupertinoIcons.chevron_right,
                              color: AppColors.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
