import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/cache/operational_cache.dart';
import '../../../core/cache/operational_fetch.dart';
import '../../../core/cache/stale_data_provider.dart';
import '../../../design_system/design_system.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/utils/property_access.dart';
import '../models/maintenance_request.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/app_page_scaffold.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/operational_refresh.dart';
import '../../../widgets/stale_data_banner.dart';
import '../../../widgets/status_chip.dart';
import '../providers/maintenance_provider.dart';

class MaintenanceListScreen extends ConsumerStatefulWidget {
  const MaintenanceListScreen({super.key});

  @override
  ConsumerState<MaintenanceListScreen> createState() =>
      _MaintenanceListScreenState();
}

class _MaintenanceListScreenState extends ConsumerState<MaintenanceListScreen> {
  String _tab = 'my';

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(myMaintenanceRequestsProvider);
    await ref.read(myMaintenanceRequestsProvider.future);
  }

  @override
  Widget build(BuildContext context) {
    final asyncRequests = ref.watch(myMaintenanceRequestsProvider);
    final residentUserId = ref.watch(authProvider).resident?.user.id;
    final access = PropertyAccess.fromSession(
      session: ref.watch(authProvider).resident,
    );
    final isStale = ref
        .watch(staleDataFlagsProvider)
        .contains(OperationalCacheKeys.maintenance);

    return AppPageScaffold(
      title: 'Maintenance',
      trailing: CupertinoButton(
        padding: EdgeInsets.zero,
        onPressed: access.canCreateMaintenance
            ? () => context.push(RoutePaths.createMaintenance)
            : null,
        child: Icon(
          CupertinoIcons.plus,
          color: access.canCreateMaintenance
              ? AppColors.accent
              : AppColors.textSecondary,
          size: 22,
        ),
      ),
      body: asyncRequests.when(
        loading: () => const LoadingIndicator(
          variant: LoadingVariant.skeletonList,
          skeletonRows: 4,
        ),
        error: (error, _) => ErrorState(
          message: operationalErrorMessage(error, showingStale: isStale),
          onRetry: () => ref.invalidate(myMaintenanceRequestsProvider),
        ),
        data: (requests) {
          final myRequests = _myRequests(requests, residentUserId);
          final buildingIssues = requests
              .where((request) => request.visibility == 'building')
              .toList();
          final visible = _tab == 'my' ? myRequests : buildingIssues;

          if (visible.isEmpty) {
            return OperationalRefreshScrollView.list(
              pageStorageKey: const PageStorageKey('maintenance_list'),
              onRefresh: () => _refresh(ref),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.md,
                    0,
                  ),
                  child: CupertinoSlidingSegmentedControl<String>(
                    groupValue: _tab,
                    onValueChanged: (value) {
                      if (value == null) return;
                      setState(() => _tab = value);
                    },
                    children: const {
                      'my': Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs,
                        ),
                        child: Text('My Requests'),
                      ),
                      'building': Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs,
                        ),
                        child: Text('Building Issues'),
                      ),
                    },
                  ),
                ),
                EmptyState(
                  title: _tab == 'my'
                      ? 'No requests yet'
                      : 'No building issues right now',
                  message: _tab == 'my'
                      ? 'Your reported and followed issues will appear here.'
                      : 'Building-wide reported issues will appear here.',
                  icon: CupertinoIcons.wrench,
                  actionLabel: 'New request',
                  onAction: access.canCreateMaintenance
                      ? () => context.push(RoutePaths.createMaintenance)
                      : null,
                ),
              ],
            );
          }

          return OperationalRefreshScrollView(
            pageStorageKey: const PageStorageKey('maintenance_list'),
            onRefresh: () => _refresh(ref),
            slivers: [
              if (isStale) const SliverToBoxAdapter(child: StaleDataBanner()),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.sm,
                  ),
                  child: CupertinoSlidingSegmentedControl<String>(
                    groupValue: _tab,
                    onValueChanged: (value) {
                      if (value == null) return;
                      setState(() => _tab = value);
                    },
                    children: const {
                      'my': Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs,
                        ),
                        child: Text('My Requests'),
                      ),
                      'building': Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs,
                        ),
                        child: Text('Building Issues'),
                      ),
                    },
                  ),
                ),
              ),
              if (_tab == 'building')
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      0,
                      AppSpacing.md,
                      AppSpacing.sm,
                    ),
                    child: Text(
                      'These issues are already reported and shared with residents.',
                      style: AppTypography.bodySm.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              SliverPadding(
                padding: const EdgeInsets.all(AppSpacing.md),
                sliver: SliverList.separated(
                  itemCount: visible.length,
                  separatorBuilder: (_, index) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final item = visible[index];
                    final latestEvent = _latestEvent(item);
                    return AppCard(
                      padding: const EdgeInsets.all(14),
                      onTap: () => context.push('/maintenance/${item.id}'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  item.title,
                                  style: AppTypography.title.copyWith(
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              StatusChip(status: item.status),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Icon(
                                _scopeIcon(item.scope),
                                size: 14,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Expanded(
                                child: Text(
                                  _scopeLabel(item),
                                  style: AppTypography.bodySm.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${item.category.replaceAll('_', ' ')} · ${item.priority}',
                            style: AppTypography.bodySm.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          if (latestEvent != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              latestEvent,
                              style: AppTypography.bodySm.copyWith(
                                color: AppColors.accent,
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  List<MaintenanceRequest> _myRequests(
    List<MaintenanceRequest> requests,
    String? residentUserId,
  ) {
    return requests.where((request) {
      if (residentUserId != null && request.residentUserId == residentUserId) {
        return true;
      }
      return request.visibility != 'building';
    }).toList();
  }

  IconData _scopeIcon(String scope) {
    switch (scope) {
      case 'unit':
        return CupertinoIcons.house;
      case 'building':
        return CupertinoIcons.building_2_fill;
      case 'asset':
        return CupertinoIcons.wrench_fill;
      case 'amenity':
        return CupertinoIcons.sparkles;
      case 'parking':
        return CupertinoIcons.car_detailed;
      case 'storage':
        return CupertinoIcons.cube_box_fill;
      default:
        return CupertinoIcons.question_circle;
    }
  }

  String _scopeLabel(MaintenanceRequest request) {
    if (request.asset != null) {
      return request.asset!.name;
    }
    if (request.scope == 'unit' && request.unitNumber != null) {
      return 'Unit ${request.unitNumber}';
    }
    return switch (request.scope) {
      'unit' => 'My Unit',
      'building' => 'Building / Common Area',
      'asset' => 'Building Equipment',
      'amenity' => 'Amenity',
      'parking' => 'Parking',
      'storage' => 'Storage',
      _ => 'Other',
    };
  }

  String? _latestEvent(MaintenanceRequest request) {
    if (request.events.isEmpty) return null;
    final sorted = [...request.events]
      ..sort((a, b) => (b.createdAt ?? '').compareTo(a.createdAt ?? ''));
    final latest = sorted.first;
    return latest.message ?? _eventLabel(latest.type);
  }

  String _eventLabel(String type) {
    return switch (type) {
      'created' => 'Submitted',
      'confirmed' => 'Confirmed by management',
      'assigned' => 'Technician assigned',
      'in_progress' => 'In progress',
      'completed' => 'Completed',
      'cancelled' => 'Cancelled',
      _ => type.replaceAll('_', ' '),
    };
  }
}
